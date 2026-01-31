import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
                  ElevatedButton(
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
                ],
              ),
          ],
        ),
      ),
    );
  }
}
