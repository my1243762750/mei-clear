import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:android_intent_plus/android_intent.dart';
import 'package:android_intent_plus/flag.dart';
import 'package:flutter_ai/utils/video_utils.dart';

class VideoExtractorScreen extends StatefulWidget {
  const VideoExtractorScreen({super.key});

  @override
  State<VideoExtractorScreen> createState() => _VideoExtractorScreenState();
}

class _VideoExtractorScreenState extends State<VideoExtractorScreen> {
  final TextEditingController _inputController = TextEditingController();
  String? _resultUrl;
  bool _isLoading = false;
  bool _isDownloading = false;
  double _downloadProgress = 0.0;
  String? _errorMessage;

  Future<void> _extractVideo() async {
    setState(() {
      _isLoading = true;
      _resultUrl = null;
      _errorMessage = null;
    });

    try {
      final input = _inputController.text.trim();
      if (input.isEmpty) {
        setState(() {
          _errorMessage = '请输入视频链接';
          _isLoading = false;
        });
        return;
      }

      final result = await VideoUtils.getWatermarkFreeVideoUrl(input);
      if (result != null) {
        setState(() {
          _resultUrl = result;
          _isLoading = false;
        });
      } else {
        setState(() {
          _errorMessage = '提取失败，请检查链接是否有效';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = '提取过程中出现错误';
        _isLoading = false;
      });
    }
  }

  Future<void> _downloadVideo(String videoUrl) async {
    setState(() {
      _isDownloading = true;
      _downloadProgress = 0.0;
    });

    try {
      // 1. 检查并申请权限 (Android 必须)
      bool hasPermission = await _checkPermission();
      if (!hasPermission) {
        throw Exception('未获得存储权限，无法下载');
      }

      // 2. 获取正确的存储路径
      String savePath;
      final fileName = 'Douyin_${DateTime.now().millisecondsSinceEpoch}.mp4';

      if (Platform.isAndroid) {
        // Android: 保存到公共 Download 目录: /storage/emulated/0/Download
        savePath = '/storage/emulated/0/Download/$fileName';
      } else {
        // iOS: 保存到文档目录
        final directory = await getApplicationDocumentsDirectory();
        savePath = '${directory.path}/$fileName';
      }

      // 3. 确保目录存在 (针对 Android 可能会有不同挂载点的情况)
      // 如果硬编码路径失败，尝试回退方案
      try {
        final file = File(savePath);
        if (!await file.parent.exists()) {
           // 如果 /storage/emulated/0/Download 不存在，回退到应用私有目录
           final directory = await getExternalStorageDirectory();
           savePath = '${directory!.path}/$fileName';
        }
      } catch (e) {
         // 忽略检查异常，让 http 去尝试写入
      }

      // 4. 发送下载请求
      final response = await http.get(
        Uri.parse(videoUrl),
        headers: {
          'User-Agent': 'Mozilla/5.0 (iPhone; CPU iPhone OS 16_6 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/16.6 Mobile/15E148 Safari/604.1'
        },
      );

      if (response.statusCode == 200) {
          final file = File(savePath);
          await file.writeAsBytes(response.bodyBytes);
          
          // ✅ 下载成功后，显示提示并提供跳转按钮
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('下载成功！保存在: $savePath'),
                duration: const Duration(seconds: 5), // 显示久一点
                action: SnackBarAction(
                  label: '📂 打开文件夹', // 👈 按钮文字改了
                  textColor: Colors.yellow,
                  onPressed: () {
                    // 🚀 点击后执行跳转
                    _openDownloadFolder();
                  },
                ),
              ),
            );
          }
          
          // 可选：通知相册刷新 (Android)
          if (Platform.isAndroid) {
            try {
               // 这一步通常需要 media_scanner 插件，或者让用户去文件管理器的"下载"里找
            } catch(e) {}
          }
        } else {
          throw Exception('下载失败 HTTP ${response.statusCode}');
        }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('下载出错：$e')),
      );
    } finally {
      setState(() {
        _isDownloading = false;
      });
    }
  }

  // 新增：权限检查函数
  Future<bool> _checkPermission() async {
    if (Platform.isAndroid) {
      // Android 11+ (API 30+) 不需要 WRITE_EXTERNAL_STORAGE 也能写入公共 Download 目录
      // 但为了兼容旧版本，还是走一遍流程
      
      // 检查存储权限
      var status = await Permission.storage.status;
      if (!status.isGranted) {
        status = await Permission.storage.request();
      }
      return status.isGranted;
    }
    return true;
  }

  // ✨ 新增：打开系统下载文件夹的方法
  Future<void> _openDownloadFolder() async {
    if (Platform.isAndroid) {
      try {
        // 发送专门的 Intent：打开系统"下载"应用
        const intent = AndroidIntent(
          action: 'android.intent.action.VIEW_DOWNLOADS',
          flags: <int>[Flag.FLAG_ACTIVITY_NEW_TASK], // 必须加上这个 Flag
        );
        await intent.launch();
      } catch (e) {
        // 如果有些魔改安卓系统没有"下载"APP，这是兜底提示
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('无法直接打开文件夹，请手动前往文件管理器的 Download 目录')),
          );
        }
      }
    } else {
      // iOS 没办法直接打开"文件"App的特定目录，通常只能提示
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('iOS 请手动打开"文件" App 查看')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: const Text('无水印视频提取'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              '请输入视频链接（支持抖音等平台）',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _inputController,
              decoration: InputDecoration(
                border: const OutlineInputBorder(),
                hintText: '例如：https://v.douyin.com/xxxxxx/',
                errorText: _errorMessage,
                suffixIcon: _inputController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          setState(() {
                            _inputController.clear();
                            _errorMessage = null;
                          });
                        },
                      )
                    : null,
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _isLoading ? null : _extractVideo,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                textStyle: const TextStyle(fontSize: 16),
              ),
              child: _isLoading
                  ? const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircularProgressIndicator(color: Colors.white),
                        SizedBox(width: 10),
                        Text('提取中...'),
                      ],
                    )
                  : const Text('提取无水印视频'),
            ),
            const SizedBox(height: 30),
            if (_resultUrl != null)
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    '无水印视频链接：',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey),
                      borderRadius: BorderRadius.circular(8),
                      color: Colors.grey[50],
                    ),
                    child: Text(
                      _resultUrl!,
                      style: const TextStyle(fontSize: 14),
                      textAlign: TextAlign.justify,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () {
                            // 复制到剪贴板
                            Clipboard.setData(ClipboardData(text: _resultUrl!));
                            // 显示成功提示
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('链接已复制到剪贴板')),
                            );
                          },
                          child: const Text('复制链接'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: _isDownloading ? null : () => _downloadVideo(_resultUrl!),
                          child: _isDownloading
                              ? const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    CircularProgressIndicator(color: Colors.white),
                                    SizedBox(width: 10),
                                    Text('下载中...'),
                                  ],
                                )
                              : const Text('下载视频'),
                        ),
                      ),
                    ],
                  ),
                  if (_isDownloading)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: LinearProgressIndicator(value: _downloadProgress),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
