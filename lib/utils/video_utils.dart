import 'dart:async';
import 'dart:convert';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';

class ExtractResult {
  final String? videoUrl;
  final String? errorReason;

  const ExtractResult({this.videoUrl, this.errorReason});

  bool get isSuccess => videoUrl != null;
}

class VideoUtils {
  static const String userAgent =
      'Mozilla/5.0 (iPhone; CPU iPhone OS 16_6 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/16.6 Mobile/15E148 Safari/604.1';

  static String? extractUrl(String text) {
    final regex = RegExp(r'(https?:\/\/[^\s]+)');
    final match = regex.firstMatch(text);
    return match?.group(0);
  }

  static Future<ExtractResult> getWatermarkFreeVideoUrl(String input) async {
    final shortUrl = extractUrl(input);
    if (shortUrl == null) {
      return const ExtractResult(errorReason: '无法识别链接格式');
    }

    final Completer<ExtractResult> completer = Completer();
    HeadlessInAppWebView? headlessWebView;

    try {
      headlessWebView = HeadlessInAppWebView(
        initialUrlRequest: URLRequest(url: WebUri(shortUrl)),
        initialSettings: InAppWebViewSettings(
          userAgent: userAgent,
          javaScriptEnabled: true,
          useShouldInterceptRequest: true,
        ),
        shouldOverrideUrlLoading: (controller, navigationAction) async {
          var uri = navigationAction.request.url!;
          if (!["http", "https"].contains(uri.scheme)) {
            return NavigationActionPolicy.CANCEL;
          }
          return NavigationActionPolicy.ALLOW;
        },
        onLoadStop: (controller, url) async {
          String? pageTitle;
          try {
            pageTitle = await controller.getTitle();
          } catch (_) {}

          for (int i = 0; i < 15; i++) {
            if (completer.isCompleted) break;

            try {
              final result = await controller.evaluateJavascript(source: r'''
                (function() {
                    function isVideoUrl(url) {
                        if (!url || typeof url !== 'string') return false;
                        if (!url.startsWith('http://') && !url.startsWith('https://')) return false;
                        if (url.includes('.css') || url.includes('.js') || url.includes('.html') || url.includes('.json')) return false;
                        if (url.includes('/video/') || url.includes('.mp4') || url.includes('.m3u8') || url.includes('.ts')) return true;
                        if (url.includes('play_addr') || url.includes('playwm') || url.includes('play')) return true;
                        if (url.match(/https?:\/\/[^\/]+\/[^\/]+\/video\//)) return true;
                        return false;
                    }

                    var videoUrl = null;

                    try { if (window.__playinfo__?.video?.play_addr?.url_list?.[0]) { var u = window.__playinfo__.video.play_addr.url_list[0]; if (isVideoUrl(u)) videoUrl = u; } } catch(e) {}
                    if (!videoUrl) { try { if (window._playinfo_?.video?.play_addr?.url_list?.[0]) { var u = window._playinfo_.video.play_addr.url_list[0]; if (isVideoUrl(u)) videoUrl = u; } } catch(e) {} }

                    if (!videoUrl) {
                        try {
                            var data = document.getElementById('RENDER_DATA');
                            if (data) {
                                var str = JSON.parse(decodeURIComponent(data.innerText));
                                var raw = JSON.stringify(str);
                                var regex = /"play_addr".*?"url_list":\["(.*?)"/g;
                                var match;
                                while ((match = regex.exec(raw)) !== null) {
                                    if (isVideoUrl(match[1])) { videoUrl = match[1]; break; }
                                }
                                if (!videoUrl) {
                                    var regex2 = /"video".*?"play_addr".*?"url_list":\["(.*?)"/g;
                                    while ((match = regex2.exec(raw)) !== null) {
                                        if (isVideoUrl(match[1])) { videoUrl = match[1]; break; }
                                    }
                                }
                            }
                        } catch(e) {}
                    }

                    if (!videoUrl) {
                        try {
                            var scripts = document.querySelectorAll('script');
                            for (var s = 0; s < scripts.length; s++) {
                                var text = scripts[s].innerText || '';
                                if (text.includes('play_addr')) {
                                    var regex = /"url_list":\["(https?[^"]+)"/g;
                                    var match;
                                    while ((match = regex.exec(text)) !== null) {
                                        var u = match[1].replace(/\\u002F/g, '/').replace(/\\\//g, '/');
                                        if (isVideoUrl(u)) { videoUrl = u; break; }
                                    }
                                    if (videoUrl) break;
                                }
                            }
                        } catch(e) {}
                    }

                    if (!videoUrl) {
                        try {
                            var links = document.querySelectorAll('link[rel="preload"], link[as="video"], link[type*="video"]');
                            for (var l = 0; l < links.length; l++) {
                                var href = links[l].href;
                                if (isVideoUrl(href)) { videoUrl = href; break; }
                            }
                        } catch(e) {}
                    }

                    if (!videoUrl) {
                        try {
                            var videos = document.querySelectorAll('video source');
                            for (var k = 0; k < videos.length; k++) {
                                var src = videos[k].src;
                                if (isVideoUrl(src) && !src.includes('blob:')) { videoUrl = src; break; }
                            }
                        } catch(e) {}
                    }

                    if (!videoUrl) {
                        try {
                            var videos = document.querySelectorAll('video');
                            for (var k = 0; k < videos.length; k++) {
                                var src = videos[k].src;
                                if (isVideoUrl(src) && !src.includes('blob:')) { videoUrl = src; break; }
                            }
                        } catch(e) {}
                    }

                    var pageType = 'unknown';
                    if (!videoUrl) {
                        var t = document.title || '';
                        var desc = (document.querySelector('meta[name="description"]')?.content || '');
                        if (t.includes('\u56FE\u6587') || desc.includes('\u56FE\u6587') || document.querySelector('.note_container') || document.querySelector('.image-container')) {
                            pageType = 'image_post';
                        }
                    }

                    return JSON.stringify({ url: videoUrl, pageType: pageType });
                })();
              ''');

              if (result != null && result.toString().isNotEmpty && result.toString() != "null") {
                try {
                  final parsed = jsonDecode(result.toString());
                  final videoUrl = parsed['url'] as String?;
                  final pageType = parsed['pageType'] as String?;

                  if (videoUrl != null && videoUrl.isNotEmpty) {
                    String finalUrl = videoUrl;
                    if (finalUrl.contains('playwm')) {
                      finalUrl = finalUrl.replaceAll('playwm', 'play');
                    }
                    if (!completer.isCompleted) completer.complete(ExtractResult(videoUrl: finalUrl));
                    return;
                  }

                  if (pageType == 'image_post') {
                    if (!completer.isCompleted) completer.complete(const ExtractResult(errorReason: '这个链接是图文内容，没有视频可以提取'));
                    return;
                  }
                } catch (_) {}
              }
            } catch (_) {}

            await Future.delayed(const Duration(milliseconds: 600));
          }

          if (!completer.isCompleted) {
            String reason = '未能解析到视频链接';
            if (pageTitle != null && pageTitle.isNotEmpty) {
              reason += '（页面标题：$pageTitle）';
            } else {
              reason += '，可能链接已失效或需要登录';
            }
            completer.complete(ExtractResult(errorReason: reason));
          }
        },
      );

      await headlessWebView.run();
      return await completer.future.timeout(const Duration(seconds: 25), onTimeout: () {
        return const ExtractResult(errorReason: '解析超时，请检查网络后重试');
      });
    } catch (e) {
      return ExtractResult(errorReason: '系统错误：$e');
    } finally {
      headlessWebView?.dispose();
    }
  }
}
