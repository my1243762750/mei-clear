import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';

class VideoUtils {
  // 模拟 iPhone 的 UserAgent (必须)
  static const String userAgent =
      'Mozilla/5.0 (iPhone; CPU iPhone OS 16_6 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/16.6 Mobile/15E148 Safari/604.1';

  /// 提取链接 (保持不变)
  static String? extractUrl(String text) {
    final regex = RegExp(r'(https?:\/\/[^\s]+)');
    final match = regex.firstMatch(text);
    return match?.group(0);
  }

  /// 核心方法：使用 Headless WebView 提取视频
  static Future<String?> getWatermarkFreeVideoUrl(String input) async {
    final shortUrl = extractUrl(input);
    if (shortUrl == null) return null;

    final Completer<String?> completer = Completer();
    HeadlessInAppWebView? headlessWebView;

    try {
      debugPrint("🚀 开始解析链接: $shortUrl");
      
      headlessWebView = HeadlessInAppWebView(
        initialUrlRequest: URLRequest(url: WebUri(shortUrl)),
        initialSettings: InAppWebViewSettings(
          userAgent: userAgent,
          isInspectable: true,
          javaScriptEnabled: true,
          useShouldInterceptRequest: true,
        ),
        shouldOverrideUrlLoading: (controller, navigationAction) async {
          var uri = navigationAction.request.url!;
          
          // 如果不是 http 或 https 协议（比如 snssdk1128://），直接禁止跳转
          if (!["http", "https"].contains(uri.scheme)) {
            debugPrint("🚫 拦截到非 HTTP 跳转: $uri");
            return NavigationActionPolicy.CANCEL;
          }
          
          return NavigationActionPolicy.ALLOW;
        },
        onLoadStop: (controller, url) async {
          debugPrint("✅ 页面加载停止: $url");
          
          // 打印页面标题，检查是否被拦截或在验证码页面
          final title = await controller.getTitle();
          debugPrint("📄 当前页面标题: $title");

          // === 关键修改：轮询检测机制 ===
          // 尝试 10 次，每次间隔 800 毫秒，等待数据 Hydration 完成
          for (int i = 0; i < 10; i++) {
            if (completer.isCompleted) break;
            
            debugPrint("🔄 第 ${i + 1} 次尝试提取数据...");
            
            try {
              final result = await controller.evaluateJavascript(source: r'''
                (function() {
                    // 🔍 增加一个“验毒”函数：确保提取到的是视频，而不是 CSS/JS/HTML
                    function isVideoUrl(url) {
                        if (!url) return false;
                        if (!url.startsWith('http')) return false;
                        // 排除 CSS, JS, HTML 等非视频资源
                        if (url.includes('.css') || url.includes('.js') || url.includes('.html')) return false;
                        // 必须包含视频特征 (虽然 play_addr 不一定有 .mp4 后缀，但通常不会长得像静态资源)
                        return true;
                    }

                    // 1. 尝试从 __playinfo__
                    try {
                      if (window.__playinfo__?.video?.play_addr?.url_list?.[0]) {
                          var url = window.__playinfo__.video.play_addr.url_list[0];
                          if (isVideoUrl(url)) return url;
                      }
                    } catch(e) {}
                    
                    // 2. 尝试从 _playinfo_
                    try {
                      if (window._playinfo_?.video?.play_addr?.url_list?.[0]) {
                          var url = window._playinfo_.video.play_addr.url_list[0];
                          if (isVideoUrl(url)) return url;
                      }
                    } catch(e) {}
                    
                    // 3. 尝试从 RENDER_DATA (修复了这里)
                    try {
                      var renderData = document.getElementById('RENDER_DATA');
                      if(renderData) {
                          var json = JSON.parse(decodeURIComponent(renderData.innerText));
                          var str = JSON.stringify(json);
                          
                          // 🔴 修复核心：使用正则循环匹配，而不是只匹配第一个
                          // 因为第一个可能是 CSS，我们需要往后找，直到找到真的视频
                          var regex = /"play_addr".*?"url_list":\["(.*?)"/g;
                          var match;
                          while ((match = regex.exec(str)) !== null) {
                              var potentialUrl = match[1];
                              // 只有通过了验毒测试，才返回
                              if (isVideoUrl(potentialUrl)) {
                                  return potentialUrl;
                              }
                          }
                      }
                    } catch(e) {}
                    
                    // 4. 兜底：DOM 查找 (也加上了验毒)
                    var videos = document.querySelectorAll('video');
                    for (var k = 0; k < videos.length; k++) {
                        var src = videos[k].src;
                        // 排除 blob 且必须通过验毒
                        if (isVideoUrl(src) && !src.includes('blob:')) {
                            return src;
                        }
                    }
                    return null;
                })();
              ''');

              if (result != null && result.toString().isNotEmpty && result.toString() != "null") {
                String videoUrl = result.toString();
                // 替换水印参数
                if (videoUrl.contains('playwm')) {
                  videoUrl = videoUrl.replaceAll('playwm', 'play');
                }
                
                debugPrint("🎉 提取成功: $videoUrl");
                if (!completer.isCompleted) completer.complete(videoUrl);
                return;
              }
              
            } catch (e) {
              debugPrint("⚠️ JS执行出错: $e");
            }

            // 等待一段时间再重试
            await Future.delayed(const Duration(milliseconds: 800));
          }
          
          debugPrint("❌ 所有重试均失败，未提取到链接");
        },
      );

      await headlessWebView.run();

      // 设置总超时时间 20 秒
      return await completer.future.timeout(const Duration(seconds: 20), onTimeout: () {
        debugPrint("⏰ 解析超时");
        return null;
      });

    } catch (e) {
      debugPrint("❌ 系统异常: $e");
      return null;
    } finally {
      // 销毁 webview
      headlessWebView?.dispose();
    }
  }
}
