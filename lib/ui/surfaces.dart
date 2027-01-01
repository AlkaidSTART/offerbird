import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../model.dart';
import 'palette.dart';

/// Unified minimalist page surface with a single calm background across every page.
class Surface extends StatelessWidget {
  final Widget child;
  const Surface(this.child, {super.key});
  @override
  Widget build(BuildContext context) {
    final p = paletteOf(context);
    return Scaffold(
      backgroundColor: p.bg,
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: child,
          ),
        ),
      ),
    );
  }
}

BoxDecoration glassDecoration(
  BuildContext context, {
  double radius = 18,
  Color? color,
  bool blur = false,
  Color? borderColor,
}) {
  final p = paletteOf(context);
  final isSolidPrimary = color != null && color == p.primaryBg;
  return BoxDecoration(
    borderRadius: BorderRadius.circular(radius),
    color: color ?? (blur ? p.cardTop.withValues(alpha: 0.90) : p.cardTop),
    border: Border.all(
      color: borderColor ?? (isSolidPrimary ? Colors.transparent : p.border),
      width: 1.0,
    ),
  );
}

class Glass extends StatelessWidget {
  final Widget child;
  final double radius;
  final bool blur;
  final Color? color;
  final Color? borderColor;
  final Color? glowColor;
  const Glass(
    this.child, {
    super.key,
    this.radius = 18,
    this.blur = false,
    this.color,
    this.borderColor,
    this.glowColor,
  });
  @override
  Widget build(BuildContext context) {
    final p = paletteOf(context);
    final box = DecoratedBox(
      decoration: glassDecoration(
        context,
        radius: radius,
        color: color,
        blur: blur,
        borderColor: borderColor,
      ),
      child: Material(type: MaterialType.transparency, child: child),
    );
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(
            color: p.shadow,
            blurRadius: 10,
            offset: const Offset(0, 3),
            spreadRadius: -3,
          ),
          BoxShadow(
            color: p.shadow.withValues(alpha: p.shadow.a * 0.5),
            blurRadius: 2,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: blur
            ? BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: box,
              )
            : box,
      ),
    );
  }
}

/// Signature minimalist neutral squircle icon container.
class IconBadge extends StatelessWidget {
  final IconData icon;
  final double size;
  final double iconSize;
  final double radius;
  final Color? color;
  final Color? backgroundColor;

  const IconBadge(
    this.icon, {
    super.key,
    this.size = 36,
    this.iconSize = 19,
    this.radius = 12,
    this.color,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final p = paletteOf(context);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: backgroundColor ?? p.track,
        borderRadius: BorderRadius.circular(radius),
      ),
      alignment: Alignment.center,
      child: Icon(icon, size: iconSize, color: color ?? p.textPrimary),
    );
  }
}

typedef _BrandAsset = ({String asset, bool fullBleed});
typedef _BrandDef = ({
  String name,
  String asset,
  bool fullBleed,
  List<String> keywords,
});

/// Explicit marker stored in `Application.info['icon']` when the user chooses
/// the built-in default company icon (`Icons.business_rounded`).
const defaultLogoIconKey = 'default';

/// Single source of truth for preset platforms & Chinese/global tech companies.
/// More specific sub-brands are listed before their parent brands so matching
/// always picks the closest icon (e.g. 阿里云 before 阿里巴巴, 网易云音乐 before 网易).
const _brandRegistry = <_BrandDef>[
  // 招聘平台
  (
    name: 'BOSS 直聘',
    asset: 'assets/icons/boss.png',
    fullBleed: true,
    keywords: ['boss直聘', 'boss', 'zhipin', '直聘'],
  ),
  (
    name: '牛客',
    asset: 'assets/icons/nowcoder.png',
    fullBleed: true,
    keywords: ['牛客网', '牛客', 'nowcoder'],
  ),
  (
    name: '猎聘',
    asset: 'assets/icons/liepin.png',
    fullBleed: true,
    keywords: ['猎聘', 'liepin'],
  ),
  (
    name: '智联招聘',
    asset: 'assets/icons/zhaopin.png',
    fullBleed: true,
    keywords: ['智联招聘', '智联', 'zhaopin'],
  ),
  (
    name: '国家大学生就业平台',
    asset: 'assets/icons/ncss.svg',
    fullBleed: false,
    keywords: ['国家大学生就业', 'ncss', '24365'],
  ),

  // 热门互联网与电商
  (
    name: '字节跳动',
    asset: 'assets/icons/bytedance.svg',
    fullBleed: false,
    keywords: ['字节跳动', 'bytedance', '字节', '抖音', 'douyin', 'tiktok'],
  ),
  (
    name: '飞书',
    asset: 'assets/icons/feishu.svg',
    fullBleed: true,
    keywords: ['飞书', 'feishu', 'lark'],
  ),
  (
    name: '微信',
    asset: 'assets/icons/wechat.svg',
    fullBleed: false,
    keywords: ['微信', 'wechat', 'weixin'],
  ),
  (
    name: 'QQ',
    asset: 'assets/icons/qq.svg',
    fullBleed: false,
    keywords: ['tencentqq', '腾讯qq', 'qq'],
  ),
  (
    name: '腾讯',
    asset: 'assets/icons/tencent.svg',
    fullBleed: false,
    keywords: ['腾讯', 'tencent'],
  ),
  (
    name: '美团',
    asset: 'assets/icons/meituan.svg',
    fullBleed: true,
    keywords: ['美团', 'meituan', '美团点评', '大众点评'],
  ),
  (
    name: '得物',
    asset: 'assets/icons/dewu.svg',
    fullBleed: true,
    keywords: ['得物', 'dewu', 'poizon', '毒app'],
  ),
  (
    name: '阿里云',
    asset: 'assets/icons/alibabacloud.svg',
    fullBleed: false,
    keywords: ['阿里云', 'alibabacloud', 'alibaba cloud', 'aliyun'],
  ),
  (
    name: '支付宝',
    asset: 'assets/icons/alipay.svg',
    fullBleed: false,
    keywords: ['支付宝', 'alipay'],
  ),
  (
    name: '淘宝',
    asset: 'assets/icons/taobao.svg',
    fullBleed: false,
    keywords: ['淘宝', 'taobao', '天猫', 'tmall'],
  ),
  (
    name: '蚂蚁集团',
    asset: 'assets/icons/antgroup.svg',
    fullBleed: false,
    keywords: ['蚂蚁集团', '蚂蚁金服', '蚂蚁', 'antgroup', 'ant group'],
  ),
  (
    name: '钉钉',
    asset: 'assets/icons/dingtalk.svg',
    fullBleed: true,
    keywords: ['钉钉', 'dingtalk'],
  ),
  (
    name: '阿里巴巴',
    asset: 'assets/icons/alibaba.svg',
    fullBleed: false,
    keywords: ['阿里巴巴', 'alibaba', '淘天', '阿里'],
  ),
  (
    name: '京东',
    asset: 'assets/icons/jd.svg',
    fullBleed: true,
    keywords: ['京东', 'jd.com', 'jd'],
  ),
  (
    name: '拼多多',
    asset: 'assets/icons/pinduoduo.svg',
    fullBleed: true,
    keywords: ['拼多多', 'pinduoduo', 'pdd', 'temu'],
  ),
  (
    name: '小红书',
    asset: 'assets/icons/xiaohongshu.svg',
    fullBleed: false,
    keywords: ['小红书', 'xiaohongshu', 'rednote', 'xhs'],
  ),
  (
    name: '快手',
    asset: 'assets/icons/kuaishou.svg',
    fullBleed: false,
    keywords: ['快手', 'kuaishou'],
  ),
  (
    name: '哔哩哔哩',
    asset: 'assets/icons/bilibili.svg',
    fullBleed: false,
    keywords: ['哔哩哔哩', 'bilibili', 'b站'],
  ),
  (
    name: '百度',
    asset: 'assets/icons/baidu.svg',
    fullBleed: false,
    keywords: ['百度', 'baidu'],
  ),
  (
    name: '网易云音乐',
    asset: 'assets/icons/neteasecloudmusic.svg',
    fullBleed: false,
    keywords: ['网易云音乐', '云音乐', 'neteasecloudmusic'],
  ),
  (
    name: '网易',
    asset: 'assets/icons/netease.svg',
    fullBleed: false,
    keywords: ['网易', 'netease'],
  ),
  (
    name: '滴滴',
    asset: 'assets/icons/didi.svg',
    fullBleed: true,
    keywords: ['滴滴', 'didi'],
  ),
  (
    name: '携程',
    asset: 'assets/icons/ctrip.svg',
    fullBleed: false,
    keywords: ['携程', 'ctrip', 'trip.com', 'tripdotcom'],
  ),
  (
    name: '微博',
    asset: 'assets/icons/weibo.svg',
    fullBleed: false,
    keywords: ['微博', '新浪微博', 'sinaweibo', 'weibo'],
  ),
  (
    name: '知乎',
    asset: 'assets/icons/zhihu.svg',
    fullBleed: false,
    keywords: ['知乎', 'zhihu'],
  ),
  (
    name: '顺丰',
    asset: 'assets/icons/sfexpress.svg',
    fullBleed: true,
    keywords: ['顺丰', 'sfexpress', 'sf express', 'sf'],
  ),
  (
    name: 'Shopee',
    asset: 'assets/icons/shopee.svg',
    fullBleed: false,
    keywords: ['shopee', '虾皮'],
  ),

  // 硬件、通信与新能源车
  (
    name: '小米',
    asset: 'assets/icons/xiaomi.svg',
    fullBleed: true,
    keywords: ['小米', 'xiaomi', 'miui'],
  ),
  (
    name: '华为',
    asset: 'assets/icons/huawei.svg',
    fullBleed: false,
    keywords: ['华为', 'huawei'],
  ),
  (
    name: '荣耀',
    asset: 'assets/icons/honor.svg',
    fullBleed: false,
    keywords: ['荣耀', 'honor'],
  ),
  (
    name: 'OPPO',
    asset: 'assets/icons/oppo.svg',
    fullBleed: false,
    keywords: ['oppo'],
  ),
  (
    name: 'vivo',
    asset: 'assets/icons/vivo.svg',
    fullBleed: false,
    keywords: ['vivo', 'iqoo'],
  ),
  (
    name: '联想',
    asset: 'assets/icons/lenovo.svg',
    fullBleed: false,
    keywords: ['联想', 'lenovo'],
  ),
  (
    name: '大疆',
    asset: 'assets/icons/dji.svg',
    fullBleed: false,
    keywords: ['大疆', 'dji'],
  ),
  (
    name: '中兴',
    asset: 'assets/icons/zte.svg',
    fullBleed: false,
    keywords: ['中兴', 'zte'],
  ),
  (
    name: '比亚迪',
    asset: 'assets/icons/byd.svg',
    fullBleed: false,
    keywords: ['比亚迪', 'byd'],
  ),
  (
    name: '蔚来',
    asset: 'assets/icons/nio.svg',
    fullBleed: true,
    keywords: ['蔚来', 'nio'],
  ),
  (
    name: '小鹏',
    asset: 'assets/icons/xpeng.svg',
    fullBleed: false,
    keywords: ['小鹏', 'xpeng'],
  ),

  // 游戏、AI 与金融科技
  (
    name: '米哈游',
    asset: 'assets/icons/mihoyo.svg',
    fullBleed: false,
    keywords: ['米哈游', 'mihoyo', 'hoyoverse'],
  ),
  (
    name: 'DeepSeek',
    asset: 'assets/icons/deepseek.svg',
    fullBleed: false,
    keywords: ['deepseek', '深度求索'],
  ),
  (
    name: '智谱',
    asset: 'assets/icons/zhipu.svg',
    fullBleed: false,
    keywords: ['智谱', 'zhipu', 'glm'],
  ),
  (
    name: '月之暗面',
    asset: 'assets/icons/moonshot.svg',
    fullBleed: false,
    keywords: ['月之暗面', 'moonshot', 'kimi'],
  ),
  (
    name: 'MiniMax',
    asset: 'assets/icons/minimax.svg',
    fullBleed: false,
    keywords: ['minimax', '稀宇科技', '稀宇', '海螺ai'],
  ),
  (
    name: '科大讯飞',
    asset: 'assets/icons/iflytek.svg',
    fullBleed: false,
    keywords: ['科大讯飞', '讯飞', 'iflytek'],
  ),
  (
    name: '银联',
    asset: 'assets/icons/unionpay.svg',
    fullBleed: false,
    keywords: ['中国银联', '银联', 'unionpay'],
  ),

  // 全球科技大厂
  (
    name: '英伟达',
    asset: 'assets/icons/nvidia.svg',
    fullBleed: false,
    keywords: ['英伟达', 'nvidia'],
  ),
  (
    name: '英特尔',
    asset: 'assets/icons/intel.svg',
    fullBleed: false,
    keywords: ['英特尔', 'intel'],
  ),
  (
    name: '高通',
    asset: 'assets/icons/qualcomm.svg',
    fullBleed: false,
    keywords: ['高通', 'qualcomm'],
  ),
  (
    name: '苹果',
    asset: 'assets/icons/apple.svg',
    fullBleed: false,
    keywords: ['苹果', 'apple'],
  ),
  (
    name: '微软',
    asset: 'assets/icons/microsoft.svg',
    fullBleed: false,
    keywords: ['微软', 'microsoft'],
  ),
  (
    name: '谷歌',
    asset: 'assets/icons/google.svg',
    fullBleed: false,
    keywords: ['谷歌', 'google'],
  ),
  (
    name: '特斯拉',
    asset: 'assets/icons/tesla.svg',
    fullBleed: false,
    keywords: ['特斯拉', 'tesla'],
  ),
];

/// Ordered list of selectable built-in brand icons for the icon picker.
final List<String> brandIconOptions = List<String>.unmodifiable(
  _brandRegistry.map((b) => b.name),
);

final Map<String, _BrandAsset> _brandAssets = Map<String, _BrandAsset>.unmodifiable({
  for (final b in _brandRegistry)
    b.name: (asset: b.asset, fullBleed: b.fullBleed),
  'BOSS直聘': (asset: 'assets/icons/boss.png', fullBleed: true),
  '牛客网': (asset: 'assets/icons/nowcoder.png', fullBleed: true),
});

final _asciiShortRegex = RegExp(r'^[a-z0-9]{1,4}$');
final Map<String, RegExp> _wordBoundaryCache = {};
final Map<String, String?> _brandNameCache = {};

bool _matchesKeyword(String lower, String keyword) {
  if (_asciiShortRegex.hasMatch(keyword)) {
    final re = _wordBoundaryCache.putIfAbsent(
      keyword,
      () => RegExp('(^|[^a-z0-9])${RegExp.escape(keyword)}([^a-z0-9]|\$)'),
    );
    return re.hasMatch(lower);
  }
  return lower.contains(keyword);
}

/// Returns the canonical brand name matched by [raw], or `null` if none matches.
/// Results are memoized for O(1) lookup while scrolling large application lists.
String? resolveBrandName(String raw) {
  final s = raw.trim();
  if (s.isEmpty || s == defaultLogoIconKey) return null;
  if (_brandNameCache.containsKey(s)) return _brandNameCache[s];
  final resolved = _computeBrandName(s);
  if (_brandNameCache.length > 512) _brandNameCache.clear();
  _brandNameCache[s] = resolved;
  return resolved;
}

String? _computeBrandName(String s) {
  if (_brandAssets.containsKey(s)) {
    if (s == 'BOSS直聘') return 'BOSS 直聘';
    if (s == '牛客网') return '牛客';
    return s;
  }
  final lower = s.toLowerCase();
  for (final b in _brandRegistry) {
    if (b.name.toLowerCase() == lower) return b.name;
  }
  for (final b in _brandRegistry) {
    for (final kw in b.keywords) {
      if (_matchesKeyword(lower, kw)) return b.name;
    }
  }
  return null;
}

_BrandAsset? _resolveBrand(String raw) {
  final name = resolveBrandName(raw);
  return name == null ? null : _brandAssets[name];
}

/// Resolves the effective icon source string for an [Application].
/// Priority:
/// 1. Explicit user icon choice (`info['icon']`), including `'default'` override
/// 2. Submission channel (`info['channel']`) when it matches a preset brand
/// 3. Company name (`a.company`) when it matches a preset company brand
/// 4. Raw channel fallback (renders default avatar)
String logoSourceFor(Application a) {
  final customIcon = (a.info['icon'] ?? '').trim();
  if (customIcon == defaultLogoIconKey) return '';
  if (customIcon.isNotEmpty) return customIcon;
  final channel = (a.info['channel'] ?? '').trim();
  if (channel.isNotEmpty && resolveBrandName(channel) != null) {
    return channel;
  }
  if (resolveBrandName(a.company) != null) {
    return a.company;
  }
  return channel;
}

class Logo extends ConsumerWidget {
  final String name;
  final String? source;
  final Color? colorOverride;
  final double size;
  const Logo(
    this.name, {
    this.source,
    this.colorOverride,
    this.size = 42,
    super.key,
  });
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final customColor = ref.watch(
      settings.select((opts) {
        final savedColors = opts['companyColors'];
        if (savedColors is Map) {
          final raw = savedColors[name];
          if (raw is int) return raw;
          if (raw is num) return raw.toInt();
        }
        return null;
      }),
    );
    final hasCustomColor = colorOverride != null || customColor != null;
    final brand = hasCustomColor ? null : _resolveBrand(source ?? name);
    final p = paletteOf(context);
    final avatarColor =
        colorOverride ??
        (customColor != null
            ? Color(customColor)
            : Color(companyPalette[name.hashCode.abs() % companyPalette.length]));
    final radius = size * 0.27;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final decodePx = (size * dpr).round().clamp(32, 256);
    Widget buildBrandChild(_BrandAsset item) {
      final child = item.asset.endsWith('.svg')
          ? SvgPicture.asset(
              item.asset,
              width: size,
              height: size,
              fit: item.fullBleed ? BoxFit.cover : BoxFit.contain,
            )
          : Image.asset(
              item.asset,
              width: size,
              height: size,
              fit: BoxFit.cover,
              cacheWidth: decodePx,
              cacheHeight: decodePx,
              gaplessPlayback: true,
              filterQuality: FilterQuality.medium,
            );
      return item.fullBleed
          ? child
          : Padding(padding: EdgeInsets.all(size * 0.14), child: child);
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        color: brand != null ? Colors.white : avatarColor,
        border: Border.all(
          color: brand != null
              ? p.border
              : Colors.white.withValues(alpha: 0.26),
          width: 0.75,
        ),
        boxShadow: [
          BoxShadow(
            color: p.shadow,
            blurRadius: 8,
            offset: const Offset(0, 3),
            spreadRadius: -2,
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: brand != null
          ? buildBrandChild(brand)
          : Center(
              child: Icon(
                Icons.business_rounded,
                color: Colors.white.withValues(alpha: 0.94),
                size: size * 0.50,
              ),
            ),
    );
  }
}

class StatusBadge extends StatelessWidget {
  final String label;
  final Color color;
  const StatusBadge(
    this.label, {
    required this.color,
    super.key,
  });
  @override
  Widget build(BuildContext context) {
    final inkColor = legibleInkOf(color);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.24), width: 0.75),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 11.5,
          color: inkColor,
          height: 1.1,
          letterSpacing: 0.1,
        ),
      ),
    );
  }
}

class MiniTag extends StatelessWidget {
  final String label;
  final Color? fg;
  final Color? bg;
  const MiniTag(this.label, {this.fg, this.bg, super.key});
  @override
  Widget build(BuildContext context) {
    final p = paletteOf(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
      decoration: BoxDecoration(
        color: bg ?? p.track,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          color: fg ?? p.textSecondary,
          height: 1.2,
          letterSpacing: 0.15,
        ),
      ),
    );
  }
}
