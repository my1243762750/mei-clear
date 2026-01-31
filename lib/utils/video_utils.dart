import 'package:http/http.dart' as http;

class VideoUtils {
  // 从文本中提取URL
  static String? extractUrl(String text) {
    // 清理输入文本
    String cleanedText = text.trim();
    
    // 尝试提取抖音链接
    // 匹配各种格式的抖音链接
    final douyinRegex = RegExp(r'https?:\/\/(?:v\.)?douyin\.com\/[a-zA-Z0-9\\-_]+');
    final douyinMatch = douyinRegex.firstMatch(cleanedText);
    if (douyinMatch != null) {
      String url = douyinMatch.group(0)!;
      // 清理URL，移除可能的额外字符
      url = url.replaceAll(RegExp(r'[^a-zA-Z0-9\\-_./:]'), '');
      return url;
    }
    
    // 尝试提取其他链接
    final urlRegex = RegExp(r'https?:\/\/[^\s]+');
    final match = urlRegex.firstMatch(cleanedText);
    if (match != null) {
      String url = match.group(0)!;
      // 清理URL，移除可能的额外字符
      url = url.replaceAll(RegExp(r'[^a-zA-Z0-9\\-_./:]'), '');
      return url;
    }
    return null;
  }

  // 解析短链接，获取真实URL
  static Future<String> resolveShortUrl(String shortUrl) async {
    try {
      // 清理链接，移除可能的额外字符
      String cleanedUrl = shortUrl;
      // 移除URL中的空格和其他特殊字符
      cleanedUrl = cleanedUrl.replaceAll(RegExp(r'\s+'), '');
      // 确保URL格式正确
      if (!cleanedUrl.startsWith('http://') && !cleanedUrl.startsWith('https://')) {
        cleanedUrl = 'https://' + cleanedUrl;
      }
      
      // 关键点：抖音短链接会发生 302 重定向
      // 我们需要模拟浏览器请求，跟随重定向，拿到最终的 URL
      final response = await http.get(
        Uri.parse(cleanedUrl),
        headers: {
          // 必须伪装成手机端 User-Agent
          'User-Agent': 'Mozilla/5.0 (iPhone; CPU iPhone OS 16_6 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/16.6 Mobile/15E148 Safari/604.1'
        },
      );
      return response.request?.url.toString() ?? cleanedUrl;
    } catch (e) {
      return shortUrl;
    }
  }

  // 从页面中提取视频链接
  static Future<String?> extractVideoUrl(String pageUrl) async {
    try {
      // 注意：由于Web平台的CORS限制，直接请求抖音API可能会失败
      // 但在移动端，这个请求应该能够正常工作
      
      // 模拟浏览器请求，获取页面内容
      final response = await http.get(
        Uri.parse(pageUrl),
        headers: {
          // 必须伪装成手机端 User-Agent
          'User-Agent': 'Mozilla/5.0 (iPhone; CPU iPhone OS 16_6 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/16.6 Mobile/15E148 Safari/604.1'
        },
      );

      if (response.statusCode != 200) {
        return null;
      }

      final pageContent = response.body;

      // 尝试从页面内容中提取视频链接
      
      // 1. 尝试提取包含.mp4的URL
      int mp4Index = pageContent.indexOf('.mp4');
      while (mp4Index != -1) {
        // 向前搜索http或https开头
        int startIndex = pageContent.lastIndexOf('http', mp4Index);
        if (startIndex != -1) {
          // 向后搜索结束符
          int endIndex = pageContent.indexOf('"', mp4Index);
          if (endIndex == -1) {
            endIndex = pageContent.indexOf("'", mp4Index);
          }
          if (endIndex == -1) {
            endIndex = pageContent.indexOf(' ', mp4Index);
          }
          if (endIndex == -1) {
            endIndex = pageContent.length;
          }
          // 提取URL
          final videoUrl = pageContent.substring(startIndex, endIndex);
          if (videoUrl.contains('.mp4') && videoUrl.length > 20) {
            return videoUrl;
          }
        }
        // 继续搜索下一个.mp4
        mp4Index = pageContent.indexOf('.mp4', mp4Index + 1);
      }

      // 2. 尝试提取play_addr
      final int playAddrIndex = pageContent.indexOf('play_addr');
      if (playAddrIndex != -1) {
        // 向前搜索{或[开头
        int startIndex = pageContent.lastIndexOf('{', playAddrIndex);
        if (startIndex != -1) {
          // 向后搜索}或]结束
          int endIndex = pageContent.indexOf('}', startIndex);
          if (endIndex == -1) {
            endIndex = pageContent.indexOf(']', startIndex);
          }
          if (endIndex == -1) {
            endIndex = pageContent.length;
          }
          // 提取play_addr部分
          final playAddrContent = pageContent.substring(startIndex, endIndex);
          // 在其中搜索http开头的URL
          final httpIndex = playAddrContent.indexOf('http');
          if (httpIndex != -1) {
            // 向后搜索结束符
            int urlEndIndex = playAddrContent.indexOf('"', httpIndex);
            if (urlEndIndex == -1) {
              urlEndIndex = playAddrContent.indexOf("'", httpIndex);
            }
            if (urlEndIndex == -1) {
              urlEndIndex = playAddrContent.length;
            }
            // 提取URL
            final videoUrl = playAddrContent.substring(httpIndex, urlEndIndex);
            if (videoUrl.length > 20) {
              return videoUrl;
            }
          }
        }
      }

      return null;
    } catch (e) {
      return null;
    }
  }

  // 去除视频水印
  static String removeWatermark(String videoUrl) {
    return videoUrl.replaceAll('playwm', 'play');
  }

  // 完整的无水印视频链接提取流程
  static Future<String?> getWatermarkFreeVideoUrl(String input) async {
    try {
      // 1. 提取URL
      final url = extractUrl(input);
      if (url == null) {
        return null;
      }

      // 2. 解析短链接，获取真实URL
      final resolvedUrl = await resolveShortUrl(url);

      // 3. 提取视频链接
      final videoUrl = await extractVideoUrl(resolvedUrl);
      if (videoUrl == null) {
        // 尝试直接从原始URL提取
        final directVideoUrl = await extractVideoUrl(url);
        if (directVideoUrl == null) {
          // 尝试直接构造无水印视频链接
          // 对于抖音链接，尝试从URL中提取分享码并构造链接
          if (url.contains('douyin.com')) {
            final regex = RegExp(r'douyin\.com\/([a-zA-Z0-9\\-_]+)');
            final match = regex.firstMatch(url);
            if (match != null) {
              final shareCode = match.group(1);
              if (shareCode != null && shareCode.isNotEmpty) {
                // 构造无水印视频链接
                // 注意：此链接格式可能需要根据抖音API的变化进行调整
                final constructedUrl = 'https://aweme.snssdk.com/aweme/v1/play/?video_id=$shareCode&ratio=720p&line=0';
                return constructedUrl;
              }
            }
          }
          return null;
        }
        // 4. 去除水印
        final watermarkFreeUrl = removeWatermark(directVideoUrl);
        return watermarkFreeUrl;
      }

      // 4. 去除水印
      final watermarkFreeUrl = removeWatermark(videoUrl);

      return watermarkFreeUrl;
    } catch (e) {
      return null;
    }
  }
}
