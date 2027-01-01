import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:offerbird/discovery.dart';
import 'package:offerbird/model.dart';
import 'package:offerbird/pages/edit_page.dart';
import 'package:offerbird/ui/surfaces.dart';

void main() {
  testWidgets('all supported sources and platforms render brand icons', (
    tester,
  ) async {
    final allSupported = [...sources.keys, ...platformSources.keys];

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: Wrap(
                children: [for (final name in allSupported) Logo(name)],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byIcon(Icons.business_rounded), findsNothing);
    expect(
      find.byType(SvgPicture).evaluate().length +
          find.byType(Image).evaluate().length,
      allSupported.length,
    );
  });

  testWidgets('logo resolves by source channel over company name', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: Row(
              children: [
                Logo('美团', source: '美团官网'),
                Logo('某某科技', source: 'BOSS 直聘'),
                Logo('美团', source: 'boss'),
                Logo('任意公司', source: '牛客'),
                Logo('腾讯', source: '腾讯校招'),
                Logo('华为', source: '国家大学生就业平台'),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byIcon(Icons.business_rounded), findsNothing);

    final images = tester.widgetList<Image>(find.byType(Image)).toList();
    String assetNameOf(ImageProvider provider) => switch (provider) {
      ResizeImage(:final imageProvider) => assetNameOf(imageProvider),
      AssetImage(:final assetName) => assetName,
      _ => '',
    };
    final imageAssets = images.map((img) => assetNameOf(img.image)).toList();
    expect(imageAssets, [
      'assets/icons/boss.png',
      'assets/icons/boss.png',
      'assets/icons/nowcoder.png',
    ]);
    expect(find.byType(SvgPicture), findsNWidgets(3));
  });

  testWidgets('custom company or unrecognized channel uses default avatar', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: Row(
              children: [
                Logo('自定义科技'),
                Logo('自定义科技', source: ''),
                Logo('美团', source: '内推'),
                Logo('牛客', colorOverride: Color(0xFF3366FF)),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byIcon(Icons.business_rounded), findsNWidgets(4));
    expect(find.byType(SvgPicture), findsNothing);
    expect(find.byType(Image), findsNothing);
  });

  test('logoSourceFor prefers explicit icon over channel', () {
    final fromChannel = Application(
      '美团',
      '客户端',
      '北京',
      '2026 秋招',
      [event('已投递', '已投递', '2026-12-25')],
      info: {'channel': 'BOSS 直聘'},
    );
    expect(logoSourceFor(fromChannel), 'BOSS 直聘');

    final explicitBrand = Application(
      '自定义公司',
      '前端',
      '上海',
      '2026 秋招',
      [event('已投递', '已投递', '2026-12-25')],
      info: {'channel': '内推', 'icon': '牛客'},
    );
    expect(logoSourceFor(explicitBrand), '牛客');

    final forcedDefault = Application(
      '美团',
      '后端',
      '北京',
      '2026 秋招',
      [event('已投递', '已投递', '2026-12-25')],
      info: {'channel': 'BOSS 直聘', 'icon': defaultLogoIconKey},
    );
    expect(logoSourceFor(forcedDefault), '');
  });

  testWidgets('EditPage defaults to default icon and lets user pick brand icon', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          locale: const Locale('zh', 'CN'),
          supportedLocales: const [Locale('zh', 'CN')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: const EditPage(batch: '2026 秋招'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('岗位图标'), findsOneWidget);
    expect(find.text('默认图标'), findsOneWidget);
    expect(find.byIcon(Icons.business_rounded), findsOneWidget);

    await tester.tap(find.text('岗位图标'));
    await tester.pumpAndSettle();

    expect(find.text('选择岗位图标'), findsOneWidget);
    await tester.tap(find.text('BOSS 直聘'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('BOSS 直聘'), findsOneWidget);
    final img = tester.widget<Image>(find.byType(Image));
    final provider = img.image is ResizeImage
        ? (img.image as ResizeImage).imageProvider
        : img.image;
    expect((provider as AssetImage).assetName, 'assets/icons/boss.png');
  });

  testWidgets('all preset brandIconOptions render valid vector/raster icons', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: Wrap(
                children: [for (final name in brandIconOptions) Logo(name)],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byIcon(Icons.business_rounded), findsNothing);
    expect(
      find.byType(SvgPicture).evaluate().length +
          find.byType(Image).evaluate().length,
      brandIconOptions.length,
    );
  });

  test('company name auto-matches presets with sub-brand priority and safe boundaries', () {
    // Auto-match by company name without needing info['icon'] or matching channel.
    final dewu = Application('得物App', '后端开发', '上海', batches.first, [
      event('已投递', '已投递', '2027-01-01'),
    ], info: {'channel': '内推'});
    expect(resolveBrandName(dewu.company), '得物');
    expect(logoSourceFor(dewu), '得物App');

    final meituan = Application('美团点评', '客户端', '北京', batches.first, [
      event('已投递', '已投递', '2027-01-01'),
    ]);
    expect(resolveBrandName(meituan.company), '美团');
    expect(logoSourceFor(meituan), '美团点评');

    // Sub-brands match more specific icons before parent brands.
    expect(resolveBrandName('阿里云计算有限公司'), '阿里云');
    expect(resolveBrandName('阿里巴巴集团'), '阿里巴巴');
    expect(resolveBrandName('网易云音乐'), '网易云音乐');
    expect(resolveBrandName('网易游戏'), '网易');
    expect(resolveBrandName('蚂蚁集团'), '蚂蚁集团');
    expect(resolveBrandName('支付宝'), '支付宝');
    expect(resolveBrandName('微信事业群'), '微信');
    expect(resolveBrandName('腾讯科技'), '腾讯');
    expect(resolveBrandName('小红书科技有限公司'), '小红书');
    expect(resolveBrandName('哔哩哔哩（B站）'), '哔哩哔哩');
    expect(resolveBrandName('京东科技'), '京东');
    expect(resolveBrandName('拼多多'), '拼多多');
    expect(resolveBrandName('华为技术有限公司'), '华为');
    expect(resolveBrandName('大疆创新 DJI'), '大疆');
    expect(resolveBrandName('DeepSeek 深度求索'), 'DeepSeek');
    expect(resolveBrandName('月之暗面 Kimi'), '月之暗面');
    expect(resolveBrandName('蔚来汽车'), '蔚来');

    // Short ASCII keywords must not false-positive inside unrelated words.
    expect(resolveBrandName('Opinion Studio'), isNull);
    expect(resolveBrandName('Union Tech'), isNull);
    expect(resolveBrandName('JDoodle'), isNull);
    expect(resolveBrandName('Giant AI'), isNull);
    expect(resolveBrandName('MSFT Labs'), isNull);
    expect(resolveBrandName('NIO蔚来'), '蔚来');
    expect(resolveBrandName('JD.com'), '京东');
  });

  testWidgets('EditPage live-previews auto-matched icon when typing company name', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          locale: Locale('zh', 'CN'),
          supportedLocales: [Locale('zh', 'CN')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: EditPage(batch: '2027 春招'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('默认图标'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, '公司名称 *'), '得物');
    await tester.pumpAndSettle();

    expect(find.text('自动匹配（得物）'), findsOneWidget);
    expect(find.byType(SvgPicture), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
