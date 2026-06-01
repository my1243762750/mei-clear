import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:clear_video/utils/video_utils.dart';
import 'privacy_policy_screen.dart';

enum VidStatus { idle, extracting, extracted, downloading, downloaded, failed }

class VideoExtractorScreen extends StatefulWidget {
  const VideoExtractorScreen({super.key});

  @override
  State<VideoExtractorScreen> createState() => _VideoExtractorScreenState();
}

class _VideoExtractorScreenState extends State<VideoExtractorScreen> {
  final TextEditingController _inputController = TextEditingController();
  final FocusNode _inputFocus = FocusNode();
  String? _resultUrl;
  String? _downloadedFilePath;
  VidStatus _status = VidStatus.idle;
  String? _errorMessage;
  final List<Map<String, String>> _history = [];

  Future<void> _extractAndDownload() async {
    final input = _inputController.text.trim();
    if (input.isEmpty) {
      setState(() => _errorMessage = '请输入视频链接');
      return;
    }

    setState(() {
      _status = VidStatus.extracting;
      _resultUrl = null;
      _errorMessage = null;
      _downloadedFilePath = null;
    });

    try {
      final url = await VideoUtils.getWatermarkFreeVideoUrl(input);
      if (url == null) {
        setState(() {
          _errorMessage = '提取失败，请检查链接是否有效';
          _status = VidStatus.failed;
        });
        return;
      }

      setState(() {
        _resultUrl = url;
        _status = VidStatus.extracted;
        _history.insert(0, {'url': url, 'time': _formatTime(DateTime.now())});
        if (_history.length > 20) _history.removeLast();
      });

      await _downloadVideo(url);
    } catch (e) {
      setState(() {
        _errorMessage = '提取过程中出现错误：$e';
        _status = VidStatus.failed;
      });
    }
  }

  Future<void> _downloadVideo(String videoUrl) async {
    setState(() => _status = VidStatus.downloading);

    try {
      final response = await http.get(
        Uri.parse(videoUrl),
        headers: {
          'User-Agent': 'Mozilla/5.0 (iPhone; CPU iPhone OS 16_6 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/16.6 Mobile/15E148 Safari/604.1'
        },
      );

      if (response.statusCode != 200) {
        throw HttpException('下载失败 HTTP ${response.statusCode}');
      }

      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/video_${DateTime.now().millisecondsSinceEpoch}.mp4');
      await file.writeAsBytes(response.bodyBytes);

      setState(() {
        _downloadedFilePath = file.path;
        _status = VidStatus.downloaded;
      });
    } catch (e) {
      setState(() {
        _errorMessage = '下载出错：$e';
        _status = VidStatus.failed;
      });
    }
  }

  Future<void> _shareVideo() async {
    if (_downloadedFilePath == null) return;
    await Share.shareXFiles(
      [XFile(_downloadedFilePath!)],
      text: '清影 - 无水印视频分享',
    );
  }

  void _copyLink() {
    if (_resultUrl == null) return;
    Clipboard.setData(ClipboardData(text: _resultUrl!));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('链接已复制'), duration: Duration(seconds: 1)),
    );
  }

  void _pasteFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data?.text != null) {
      _inputController.text = data!.text!;
      _extractAndDownload();
    }
  }

  String _formatTime(DateTime dt) {
    return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _inputController.dispose();
    _inputFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(theme, cs),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 8),
                    _buildInputCard(theme, cs),
                    const SizedBox(height: 16),
                    _buildExtractButton(theme, cs),
                    if (_errorMessage != null && _status == VidStatus.failed) ...[
                      const SizedBox(height: 12),
                      Text(_errorMessage!, style: TextStyle(color: cs.error, fontSize: 14), textAlign: TextAlign.center),
                    ],
                    if (_status != VidStatus.idle) ...[
                      const SizedBox(height: 24),
                      _buildStatusCard(theme, cs),
                    ],
                    if (_history.isNotEmpty) ...[
                      const SizedBox(height: 32),
                      _buildHistory(theme, cs),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(ThemeData theme, ColorScheme cs) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [cs.primary, cs.primary.withValues(alpha: 0.8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('清影', style: theme.textTheme.headlineMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text('短视频无水印提取', style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 15)),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.privacy_tip_outlined, color: Colors.white),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PrivacyPolicyScreen())),
            tooltip: '隐私政策',
          ),
        ],
      ),
    );
  }

  Widget _buildInputCard(ThemeData theme, ColorScheme cs) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: cs.outlineVariant)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.link, size: 20, color: cs.primary),
                const SizedBox(width: 8),
                Text('粘贴视频链接', style: theme.textTheme.titleSmall?.copyWith(color: cs.onSurface)),
                const Spacer(),
                Text('支持抖音等平台', style: theme.textTheme.labelSmall?.copyWith(color: cs.outline)),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _inputController,
              focusNode: _inputFocus,
              decoration: InputDecoration(
                hintText: 'https://v.douyin.com/xxxxxx/',
                hintStyle: TextStyle(color: cs.outline, fontSize: 14),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                filled: true,
                fillColor: cs.surfaceContainerHighest.withValues(alpha: 0.5),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                suffixIcon: _inputController.text.isNotEmpty
                    ? IconButton(icon: const Icon(Icons.clear, size: 20), onPressed: () => _inputController.clear())
                    : null,
              ),
              maxLines: 2,
              minLines: 1,
              textInputAction: TextInputAction.go,
              onSubmitted: (_) => _extractAndDownload(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExtractButton(ThemeData theme, ColorScheme cs) {
    final isWorking = _status == VidStatus.extracting || _status == VidStatus.downloading;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 52,
          child: ElevatedButton(
            onPressed: isWorking ? null : _extractAndDownload,
            style: ElevatedButton.styleFrom(
              backgroundColor: cs.primary,
              foregroundColor: cs.onPrimary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              elevation: 0,
            ),
            child: isWorking
                ? Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.5, color: cs.onPrimary),
                      ),
                      const SizedBox(width: 10),
                      Text(_status == VidStatus.extracting ? '解析中...' : '下载中...', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                    ],
                  )
                : const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.download_rounded, size: 22),
                      SizedBox(width: 8),
                      Text('提取无水印视频', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                    ],
                  ),
          ),
        ),
        if (!_inputController.text.contains('http'))
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: SizedBox(
              height: 44,
              child: OutlinedButton.icon(
                onPressed: _pasteFromClipboard,
                icon: const Icon(Icons.content_paste, size: 18),
                label: const Text('从剪贴板粘贴并提取'),
                style: OutlinedButton.styleFrom(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  side: BorderSide(color: cs.outlineVariant),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildStatusCard(ThemeData theme, ColorScheme cs) {
    switch (_status) {
      case VidStatus.extracting:
        return _buildStatusProgress('正在解析视频链接...', '请稍候', cs);
      case VidStatus.extracted:
        return _buildExtractedCard(theme, cs);
      case VidStatus.downloading:
        return _buildStatusProgress('正在下载无水印视频...', '请勿退出', cs);
      case VidStatus.downloaded:
        return _buildDownloadedCard(theme, cs);
      case VidStatus.failed:
        return _buildFailedCard(theme, cs);
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildStatusProgress(String title, String subtitle, ColorScheme cs) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            SizedBox(
              height: 36,
              width: 36,
              child: CircularProgressIndicator(strokeWidth: 3, color: cs.primary),
            ),
            const SizedBox(height: 16),
            Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
            const SizedBox(height: 4),
            Text(subtitle, style: TextStyle(fontSize: 13, color: cs.outline)),
          ],
        ),
      ),
    );
  }

  Widget _buildExtractedCard(ThemeData theme, ColorScheme cs) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: Colors.orange.withValues(alpha: 0.4))),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.check_circle, color: Colors.orange[700], size: 20),
                const SizedBox(width: 8),
                Text('解析成功，正在下载...', style: TextStyle(fontWeight: FontWeight.w600, color: Colors.orange[800], fontSize: 15)),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: cs.surfaceContainerHighest.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(10),
              ),
              child: SelectableText(_resultUrl ?? '', style: const TextStyle(fontSize: 13, height: 1.4)),
            ),
            const SizedBox(height: 12),
            LinearProgressIndicator(color: cs.primary, backgroundColor: cs.surfaceContainerHighest),
          ],
        ),
      ),
    );
  }

  Widget _buildDownloadedCard(ThemeData theme, ColorScheme cs) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: Colors.green.withValues(alpha: 0.4))),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.check_circle, color: Colors.green[700], size: 20),
                const SizedBox(width: 8),
                Text('下载完成', style: TextStyle(fontWeight: FontWeight.w600, color: Colors.green[700], fontSize: 15)),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: _shareVideo,
                icon: const Icon(Icons.share, size: 22),
                label: const Text('分享 / 保存视频', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: cs.primary,
                  foregroundColor: cs.onPrimary,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  elevation: 0,
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: OutlinedButton.icon(
                onPressed: _copyLink,
                icon: const Icon(Icons.copy, size: 18),
                label: const Text('复制无水印链接'),
                style: OutlinedButton.styleFrom(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  side: BorderSide(color: cs.outlineVariant),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFailedCard(ThemeData theme, ColorScheme cs) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: cs.error.withValues(alpha: 0.3))),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Icon(Icons.error_outline, color: cs.error, size: 20),
                const SizedBox(width: 8),
                Text('处理失败', style: TextStyle(fontWeight: FontWeight.w600, color: cs.error, fontSize: 15)),
              ],
            ),
            if (_resultUrl != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: cs.surfaceContainerHighest.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: SelectableText(_resultUrl!, style: const TextStyle(fontSize: 13, height: 1.4)),
              ),
              const SizedBox(height: 12),
              _actionButton(icon: Icons.copy, label: '复制链接', color: cs.primary, onTap: _copyLink),
            ],
          ],
        ),
      ),
    );
  }

  Widget _actionButton({
    required IconData icon,
    required String label,
    required Color color,
    VoidCallback? onTap,
  }) {
    return SizedBox(
      width: double.infinity,
      child: Material(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 20, color: color),
                const SizedBox(width: 6),
                Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w500)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHistory(ThemeData theme, ColorScheme cs) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.history, size: 18, color: cs.outline),
            const SizedBox(width: 6),
            Text('提取历史', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: cs.outline)),
            const Spacer(),
            if (_history.isNotEmpty)
              GestureDetector(
                onTap: () => setState(() => _history.clear()),
                child: Text('清除', style: TextStyle(fontSize: 13, color: cs.error)),
              ),
          ],
        ),
        const SizedBox(height: 8),
        ...List.generate(_history.length.clamp(0, 5), (i) {
          final item = _history[i];
          return Card(
            elevation: 0,
            margin: const EdgeInsets.only(bottom: 6),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            child: ListTile(
              dense: true,
              leading: Icon(Icons.play_circle_outline, color: cs.primary, size: 20),
              title: Text(
                item['url']!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13),
              ),
              trailing: Text(item['time']!, style: TextStyle(fontSize: 12, color: cs.outline)),
              onTap: () {
                _inputController.text = item['url']!;
                setState(() => _resultUrl = item['url']);
              },
            ),
          );
        }),
      ],
    );
  }
}
