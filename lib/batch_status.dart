import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'glass.dart';
import 'haptics.dart';
import 'model.dart';

/// Represents a target progress state that can be applied to multiple records.
class BatchTargetOption {
  final String label;
  final String stage;
  final String status;
  final String category;
  final int? colorIndex;

  const BatchTargetOption({
    required this.label,
    required this.stage,
    required this.status,
    required this.category,
    this.colorIndex,
  });
}

/// Builds the ordered list of target options for batch status updates.
List<BatchTargetOption> buildBatchTargets(Map<String, dynamic> opts) {
  final targets = <BatchTargetOption>[
    const BatchTargetOption(
      label: '未通过',
      stage: '已结束',
      status: '未通过',
      category: '面试中',
      colorIndex: 0,
    ),
    const BatchTargetOption(
      label: '初筛未通过',
      stage: '已结束',
      status: '初筛未通过',
      category: '已投递',
      colorIndex: 0,
    ),
    const BatchTargetOption(
      label: '主动退出',
      stage: '已结束',
      status: '主动退出',
      category: '已结束',
    ),
    const BatchTargetOption(
      label: '岗位关闭',
      stage: '已结束',
      status: '岗位关闭',
      category: '已结束',
    ),
  ];
  final seen = <String>{for (final t in targets) t.label};

  for (final group in groupNames(opts)) {
    if (group == '已结束' || !seen.add(group)) continue;
    targets.add(
      BatchTargetOption(
        label: group,
        stage: group,
        status: group,
        category: stages.contains(group) ? group : '面试中',
      ),
    );
  }

  for (final s in statuses(opts)) {
    if (s['off'] == true) continue;
    final name = (s['name'] ?? '').toString().trim();
    final group = (s['group'] ?? '已结束').toString();
    final category = (s['category'] ?? group).toString();
    final color = (s['color'] is num) ? (s['color'] as num).toInt() : null;
    if (name.isEmpty || !seen.add(name)) continue;
    targets.add(
      BatchTargetOption(
        label: name,
        stage: group,
        status: name,
        category: category,
        colorIndex: color,
      ),
    );
  }

  return targets;
}

/// Opens a modal bottom sheet for updating multiple applications at once,
/// supporting quick company filtering, multi-selection, and undo.
Future<void> showBatchStatusSheet(
  BuildContext context,
  WidgetRef ref, {
  required List<Application> candidates,
  String initialCompany = '全部公司',
  String initialQuery = '',
}) async {
  if (candidates.isEmpty) {
    notice(context, '暂无可批量更新的投递记录');
    return;
  }

  final undoResult = await showModalBottomSheet<
      ({int count, String targetLabel, Map<Application, Application> undoMap})>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => _BatchStatusSheet(
      candidates: candidates,
      initialCompany: initialCompany,
      initialQuery: initialQuery,
    ),
  );

  if (!context.mounted || undoResult == null || undoResult.count == 0) return;
  Haptics.success();
  notice(
    context,
    '已将 ${undoResult.count} 条移入「${undoResult.targetLabel}」',
    actionLabel: '撤销',
    onAction: () {
      ref.read(board.notifier).restoreBatch(undoResult.undoMap);
    },
  );
}

class _BatchStatusSheet extends ConsumerStatefulWidget {
  final List<Application> candidates;
  final String initialCompany;
  final String initialQuery;

  const _BatchStatusSheet({
    required this.candidates,
    required this.initialCompany,
    required this.initialQuery,
  });

  @override
  ConsumerState<_BatchStatusSheet> createState() => _BatchStatusSheetState();
}

class _BatchStatusSheetState extends ConsumerState<_BatchStatusSheet> {
  late String _company = widget.initialCompany;
  late final TextEditingController _searchCtrl = TextEditingController(
    text: widget.initialQuery,
  );
  final TextEditingController _noteCtrl = TextEditingController();
  final Set<Application> _selected = <Application>{};
  late BatchTargetOption _target;
  bool _saving = false;

  late final List<BatchTargetOption> _targets = buildBatchTargets(
    ref.read(settings),
  );

  late final List<(String name, int count)> _companyEntries = _buildCompanies();

  List<(String, int)> _buildCompanies() {
    final counts = <String, int>{};
    for (final a in widget.candidates) {
      final key = a.company.trim();
      if (key.isEmpty) continue;
      counts[key] = (counts[key] ?? 0) + 1;
    }
    final list = counts.entries.map((e) => (e.key, e.value)).toList()
      ..sort((a, b) {
        final byCount = b.$2.compareTo(a.$2);
        return byCount != 0 ? byCount : a.$1.compareTo(b.$1);
      });
    return list;
  }

  List<Application> get _visible {
    final q = _searchCtrl.text.toLowerCase().trim();
    return [
      for (final a in widget.candidates)
        if ((_company == '全部公司' || a.company.trim() == _company) &&
            (q.isEmpty || (a.company + a.role).toLowerCase().contains(q)))
          a,
    ];
  }

  @override
  void initState() {
    super.initState();
    _target = _targets.first;
    final hasValidCompany =
        _company == '全部公司' || _companyEntries.any((e) => e.$1 == _company);
    if (!hasValidCompany) _company = '全部公司';
    // Pre-select matching rows when a company filter or search query is active.
    if (_company != '全部公司' || _searchCtrl.text.trim().isNotEmpty) {
      _selected.addAll(_visible);
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  void _selectCompany(String company) {
    Haptics.tap();
    setState(() {
      _company = company;
      _selected.clear();
      if (company != '全部公司') {
        _selected.addAll(_visible);
      }
    });
  }

  void _toggleAll() {
    Haptics.tap();
    final visible = _visible;
    final allSelected =
        visible.isNotEmpty && visible.every((a) => _selected.contains(a));
    setState(() {
      if (allSelected) {
        _selected.removeAll(visible);
      } else {
        _selected.addAll(visible);
      }
    });
  }

  Future<void> _apply() async {
    if (_saving || _selected.isEmpty) return;
    setState(() => _saving = true);
    final now = DateTime.now();
    final date =
        '${now.month}月${now.day}日 ${now.hour}:${now.minute.toString().padLeft(2, '0')}';
    final entry = event(
      _target.stage,
      _target.status,
      date,
      _noteCtrl.text.trim(),
    )
      ..['category'] = _target.category
      ..['recorded'] = now.toIso8601String();
    if (_target.colorIndex != null) {
      entry['color'] = _target.colorIndex.toString();
    }
    try {
      final undoMap = await ref
          .read(board.notifier)
          .batchUpdateStatus(_selected, entry);
      if (!mounted) return;
      Navigator.pop(context, (
        count: undoMap.length,
        targetLabel: _target.label,
        undoMap: undoMap,
      ));
    } catch (_) {
      Haptics.error();
      if (!mounted) return;
      setState(() => _saving = false);
      notice(context, '批量更新失败，请重试');
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = paletteOf(context);
    final visible = _visible;
    final allSelected =
        visible.isNotEmpty && visible.every((a) => _selected.contains(a));
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.86;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Padding(
          padding: EdgeInsets.fromLTRB(16, 2, 16, 14 + bottomInset),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '批量更新状态',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.3,
                            color: p.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '已选 ${_selected.length} / ${visible.length} 条记录',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: p.textSecondary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: visible.isEmpty ? null : _toggleAll,
                    child: Text(allSelected ? '取消全选' : '全选'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (widget.candidates.length > 4 ||
                  _searchCtrl.text.isNotEmpty) ...[
                Container(
                  decoration: BoxDecoration(
                    color: p.track,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: TextField(
                    controller: _searchCtrl,
                    style: TextStyle(color: p.textPrimary, fontSize: 14),
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: '搜索公司或岗位',
                      hintStyle: TextStyle(
                        color: p.textTertiary,
                        fontSize: 13.5,
                      ),
                      prefixIcon: Icon(
                        Icons.search_rounded,
                        size: 18,
                        color: p.textSecondary,
                      ),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 10),
                      suffixIcon: _searchCtrl.text.isEmpty
                          ? null
                          : IconButton(
                              icon: Icon(
                                Icons.clear_rounded,
                                size: 17,
                                color: p.textSecondary,
                              ),
                              onPressed: () {
                                Haptics.tick();
                                setState(_searchCtrl.clear);
                              },
                            ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
              ],
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  spacing: 6,
                  children: [
                    pill(
                      '全部公司',
                      () => _selectCompany('全部公司'),
                      selected: _company == '全部公司',
                    ),
                    for (final (name, count) in _companyEntries)
                      pill(
                        '$name $count',
                        () => _selectCompany(name),
                        selected: _company == name,
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Flexible(
                child: visible.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.symmetric(vertical: 28),
                        child: Center(
                          child: Text(
                            '没有匹配的投递记录',
                            style: TextStyle(
                              fontSize: 13.5,
                              color: p.textSecondary,
                            ),
                          ),
                        ),
                      )
                    : Material(
                        color: p.cardTop,
                        clipBehavior: Clip.antiAlias,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: BorderSide(color: p.border, width: 0.9),
                        ),
                        child: ListView.separated(
                          shrinkWrap: true,
                          itemCount: visible.length,
                          separatorBuilder: (_, _) => Divider(
                            indent: 52,
                            endIndent: 14,
                            height: 0.6,
                            thickness: 0.6,
                            color: p.divider,
                          ),
                          itemBuilder: (context, index) {
                            final a = visible[index];
                            final checked = _selected.contains(a);
                            final rawColorIndex = int.tryParse(
                              a.events.first['color'] ?? '',
                            );
                            final badgeColor = rawColorIndex != null
                                ? statusColorFromIndex(
                                    p,
                                    rawColorIndex,
                                    a.stage,
                                  )
                                : stageColorOf(p, a.stage);
                            return ListTile(
                              dense: true,
                              contentPadding: const EdgeInsets.fromLTRB(
                                8,
                                2,
                                12,
                                2,
                              ),
                              leading: Checkbox(
                                value: checked,
                                visualDensity: VisualDensity.compact,
                                activeColor: p.primaryBg,
                                checkColor: p.primaryFg,
                                onChanged: (_) {
                                  Haptics.tick();
                                  setState(() {
                                    if (!checked) {
                                      _selected.add(a);
                                    } else {
                                      _selected.remove(a);
                                    }
                                  });
                                },
                              ),
                              title: Row(
                                children: [
                                  Logo(
                                    a.company,
                                    source: logoSourceFor(a),
                                    size: 28,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          a.company,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700,
                                            color: p.textPrimary,
                                          ),
                                        ),
                                        if (a.role.isNotEmpty)
                                          Text(
                                            a.role,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              color: p.textSecondary,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              trailing: StatusBadge(
                                a.status,
                                color: badgeColor,
                              ),
                              onTap: () {
                                Haptics.tick();
                                setState(() {
                                  if (!checked) {
                                    _selected.add(a);
                                  } else {
                                    _selected.remove(a);
                                  }
                                });
                              },
                            );
                          },
                        ),
                      ),
              ),
              const SizedBox(height: 12),
              Text(
                '移入状态',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: p.textSecondary,
                ),
              ),
              const SizedBox(height: 6),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  spacing: 6,
                  children: [
                    for (final option in _targets)
                      ChoiceChip(
                        label: Text(
                          option.label,
                          style: const TextStyle(fontSize: 12.5),
                        ),
                        selected: _target.label == option.label,
                        visualDensity: VisualDensity.compact,
                        onSelected: (v) {
                          if (!v) return;
                          Haptics.tap();
                          setState(() => _target = option);
                        },
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _noteCtrl,
                style: TextStyle(color: p.textPrimary, fontSize: 13.5),
                decoration: InputDecoration(
                  isDense: true,
                  filled: true,
                  fillColor: p.track,
                  hintText: '统一备注（选填）',
                  hintStyle: TextStyle(color: p.textTertiary, fontSize: 13),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _saving || _selected.isEmpty ? null : _apply,
                style: FilledButton.styleFrom(
                  backgroundColor: _selected.isEmpty ? p.track : p.primaryBg,
                  foregroundColor: _selected.isEmpty
                      ? p.textTertiary
                      : p.primaryFg,
                  minimumSize: const Size.fromHeight(46),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                ),
                child: Text(
                  _selected.isEmpty
                      ? '请先选择投递记录'
                      : '将 ${_selected.length} 条移入「${_target.label}」',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
