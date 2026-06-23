import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mei_clear/main.dart' as app;

void main() {
  // 1. 初始化集成测试绑定
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('集成测试：导航切换与页面跳转', (WidgetTester tester) async {
    // 2. 启动应用
    app.main();
    await tester.pumpAndSettle();

    // 3. 验证默认展示的是提取页面（这里会有“短视频”相关的词，我们只检测是否有“清影”或底部导航）
    expect(find.text('提取'), findsWidgets);

    // 4. 模拟点击底部导航栏的“图片”标签
    final Finder imageTab = find.text('图片');
    await tester.tap(imageTab);
    // 等待页面切换动画完成
    await tester.pumpAndSettle();

    // 5. 验证是否成功切换到了“图片工具箱”页面
    expect(find.text('图片工具箱'), findsOneWidget);

    // 6. 点击“图片压缩”卡片
    final Finder compressCard = find.text('图片压缩');
    await tester.tap(compressCard);
    await tester.pumpAndSettle();

    // 7. 验证是否跳转到了“图片压缩”详情页（详情页内有“压缩质量”等设置）
    expect(find.text('选择图片'), findsOneWidget);
    
    // 等待 2 秒以便观察效果
    await Future<void>.delayed(const Duration(seconds: 2));
  });
}
