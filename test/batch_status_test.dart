import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:offerbird/batch_status.dart';
import 'package:offerbird/glass.dart';
import 'package:offerbird/main.dart';
import 'package:offerbird/model.dart';
import 'package:offerbird/pages/edit_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('默认状态包含初筛未通过且不破坏原有面试状态索引', () {
    final defaults = statuses(const {});
    expect(defaults[0]['name'], '一面');
    expect(defaults[1]['name'], '二面');
    expect(defaults[2]['name'], 'HR 面');

    final screeningFailed = defaults.firstWhere(
      (s) => s['name'] == '初筛未通过',
    );
    expect(screeningFailed['group'], '已结束');
    expect(screeningFailed['category'], '已投递');
    expect(screeningFailed['color'], 0);
  });

  test('Board 批量更新状态支持原子写入与精确撤销', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [storage.overrideWithValue(prefs)],
    );
    addTearDown(container.dispose);

    final a1 = Application('字节跳动', '前端开发', '北京', batches.first, [
      event('已投递', '已投递', '昨天'),
    ]);
    final a2 = Application('字节跳动', '客户端开发', '上海', batches.first, [
      event('面试中', '一面', '今天'),
    ]);
    final b1 = Application('腾讯', '后端开发', '深圳', batches.first, [
      event('已投递', '已投递', '前天'),
    ]);
    await container.read(board.notifier).replace([a1, a2, b1]);

    final entry = event('已结束', '未通过', '刚刚', '统一感谢信')
      ..['category'] = '面试中'
      ..['color'] = '0';
    final undoMap = await container
        .read(board.notifier)
        .batchUpdateStatus([a1, a2], entry);

    expect(undoMap, hasLength(2));
    final updated = container.read(board);
    final updatedByte = updated.where((a) => a.company == '字节跳动').toList();
    final untouchedTencent = updated.singleWhere((a) => a.company == '腾讯');
    expect(updatedByte, everyElement(predicate<Application>((a) => a.stage == '已结束' && a.status == '未通过')));
    expect(updatedByte.first.events.first['note'], '统一感谢信');
    expect(updatedByte.first.events.length, 2);
    expect(untouchedTencent.stage, '已投递');
    expect(untouchedTencent.events.length, 1);

    // Undo restores original states while keeping untouched records intact.
    await container.read(board.notifier).restoreBatch(undoMap);
    final restored = container.read(board);
    expect(restored.where((a) => a.company == '字节跳动' && a.stage == '已投递'), hasLength(1));
    expect(restored.where((a) => a.company == '字节跳动' && a.stage == '面试中'), hasLength(1));
    expect(restored.singleWhere((a) => a.company == '腾讯').stage, '已投递');
  });

  testWidgets('编辑投递支持选择初筛未通过且无需填写面试轮次', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);

    final initial = Application('美团', '产品经理', '北京', batches.first, [
      event('已投递', '已投递', '昨天'),
    ]);
    SharedPreferences.setMockInitialValues({
      'ui.preview.v1': jsonEncode([initial]),
    });
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [storage.overrideWithValue(prefs)],
    );
    addTearDown(container.dispose);

    await t.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: ThemeData(extensions: const [AppPalette.light]),
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('zh', 'CN')],
          home: EditPage(old: initial, batch: batches.first),
        ),
      ),
    );
    await t.pumpAndSettle();

    await t.tap(find.text('看板分组'));
    await t.pumpAndSettle();
    await t.tap(find.text('已结束'));
    await t.pumpAndSettle();

    // Screening failure chip is shown under 已结束.
    expect(find.text('初筛未通过'), findsWidgets);
    await t.tap(find.widgetWithText(ChoiceChip, '初筛未通过'));
    await t.pumpAndSettle();

    // Interview round field should NOT be required or shown.
    expect(find.text('面试轮次 *'), findsNothing);

    await t.ensureVisible(find.text('保存进展'));
    await t.tap(find.text('保存进展'));
    await t.pumpAndSettle();

    final saved = container.read(board).first;
    expect(saved.stage, '已结束');
    expect(saved.status, '初筛未通过');
    expect(saved.events.first['category'], '已投递');
    expect(saved.events.first['color'], '0');
  });

  testWidgets('申请页支持按公司批量移入未通过并可撤销（含小屏无溢出校验）', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);

    final seeded = [
      Application('字节跳动', '前端开发', '北京', batches.first, [
        event('已投递', '已投递', '昨天'),
      ]),
      Application('字节跳动', '后端开发', '北京', batches.first, [
        event('已投递', '已投递', '前天'),
      ]),
      Application('腾讯', '客户端开发', '深圳', batches.first, [
        event('面试中', '一面', '今天'),
      ]),
    ];
    SharedPreferences.setMockInitialValues({
      'ui.preview.v1': jsonEncode(seeded),
    });
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [storage.overrideWithValue(prefs)],
    );
    addTearDown(container.dispose);

    await t.pumpWidget(
      UncontrolledProviderScope(container: container, child: const MyApp()),
    );
    await t.pumpAndSettle();

    await t.tap(find.text('申请').last);
    await t.pumpAndSettle();

    // Open batch status update sheet from ApplicationsTab filter bar.
    await t.ensureVisible(find.text('批量更新'));
    await t.tap(find.text('批量更新'));
    await t.pumpAndSettle();

    expect(find.text('批量更新状态'), findsOneWidget);
    // Tap company chip "字节跳动 2" -> filters and auto-selects both records.
    await t.tap(find.text('字节跳动 2'));
    await t.pumpAndSettle();

    expect(find.text('已选 2 / 2 条记录'), findsOneWidget);
    expect(find.text('将 2 条移入「未通过」'), findsOneWidget);

    await t.enterText(
      find.widgetWithText(TextField, '统一备注（选填）'),
      '收到感谢信',
    );
    await t.tap(find.text('将 2 条移入「未通过」'));
    await t.pumpAndSettle();

    // Verify batch update succeeded and SnackBar offers undo.
    final afterUpdate = container.read(board);
    expect(
      afterUpdate.where(
        (a) => a.company == '字节跳动' && a.stage == '已结束' && a.status == '未通过',
      ),
      hasLength(2),
    );
    expect(afterUpdate.singleWhere((a) => a.company == '腾讯').stage, '面试中');
    expect(find.text('已将 2 条移入「未通过」'), findsOneWidget);

    await t.tap(find.text('撤销'));
    await t.pumpAndSettle();

    final afterUndo = container.read(board);
    expect(
      afterUndo.where((a) => a.company == '字节跳动' && a.stage == '已投递'),
      hasLength(2),
    );

    // Small-screen render check for batch sheet with 初筛未通过 target.
    t.view.physicalSize = const Size(320, 680);
    await t.pumpAndSettle();
    expect(buildBatchTargets(const {}).any((o) => o.label == '初筛未通过'), isTrue);
    await t.ensureVisible(find.text('批量更新'));
    await t.tap(find.text('批量更新'));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    await t.tap(find.widgetWithText(ChoiceChip, '初筛未通过'));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });
}
