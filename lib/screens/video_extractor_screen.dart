import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:open_filex/open_filex.dart';
import 'package:gal/gal.dart';
import 'package:video_thumbnail/video_thumbnail.dart';
import 'package:video_player/video_player.dart';

import 'package:clear_video/utils/video_utils.dart';
import 'privacy_policy_screen.dart';

enum VidStatus { idle, extracting, extracted, downloading, downloaded, failed }
enum SavePath { temp, documents }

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
  Uint8List? _videoThumbnail;
  VideoPlayerController? _videoController;
  bool _videoInitialized = false;
  double _playbackSpeed = 1.0;
  VidStatus _status = VidStatus.idle;
  String? _errorMessage;
  bool _autoDownload = true;
  bool _showLink = true;
  bool _saveToAlbum = true;
  SavePath _savePath = SavePath.documents;

  Future<void> _extractVideo() async {
    _inputFocus.unfocus();
    final input = _inputController.text.trim();
    if (input.isEmpty) {
      setState(() => _errorMessage = '请输入视频链接');
      return;
    }

    _disposeVideoController();
    setState(() {
      _status = VidStatus.extracting;
      _resultUrl = null;
      _errorMessage = null;
      _downloadedFilePath = null;
      _videoThumbnail = null;
    });

    try {
      final result = await VideoUtils.getWatermarkFreeVideoUrl(input);
      if (!result.isSuccess) {
        setState(() {
          _errorMessage = result.errorReason ?? '提取失败';
          _status = VidStatus.failed;
        });
        return;
      }

      final url = result.videoUrl!;
      setState(() {
        _resultUrl = url;
        _status = VidStatus.extracted;
      });

      if (_autoDownload) {
        await _downloadVideo(url);
      }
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

      Directory dir;
      if (_savePath == SavePath.documents) {
        dir = await getApplicationDocumentsDirectory();
      } else {
        dir = await getTemporaryDirectory();
      }
      final file = File('${dir.path}/video_${DateTime.now().millisecondsSinceEpoch}.mp4');
      await file.writeAsBytes(response.bodyBytes);

      if (_saveToAlbum) {
        try {
          await Gal.putVideo(file.path);
        } catch (_) {}
      }

      _generateThumbnail(file.path);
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

  Future<void> _generateThumbnail(String path) async {
    try {
      final data = await VideoThumbnail.thumbnailData(
        video: path,
        imageFormat: ImageFormat.JPEG,
        quality: 70,
        maxWidth: 400,
      );
      if (data != null) setState(() => _videoThumbnail = data);
    } catch (_) {}
  }

  static const _channel = MethodChannel('com.clear_video/player');

  Future<void> _playVideo(String path) async {
    if (Platform.isAndroid) {
      try {
        await _channel.invokeMethod('openWithChooser', {'path': path, 'type': 'video/mp4'});
      } catch (e) {
        debugPrint('❌ 播放器错误: $e');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('无法打开播放器：$e')),
          );
        }
      }
      return;
    }
    final result = await OpenFilex.open(path, type: 'video/mp4');
    if (result.type != ResultType.done && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('无法播放：${result.message}')),
      );
    }
  }

  void _disposeVideoController() {
    _videoController?.pause();
    _videoController?.dispose();
    _videoController = null;
    _videoInitialized = false;
  }

  Future<void> _playVideoDirect(String path) async {
    if (_videoController != null) {
      _disposeVideoController();
    }
    setState(() {});
    final controller = VideoPlayerController.file(File(path));
    await controller.initialize();
    controller.addListener(() {
      if (!mounted) return;
      if (controller.value.isCompleted) setState(() {});
    });
    setState(() {
      _videoController = controller;
      _videoInitialized = true;
    });
    controller.play();
  }

  void _copyLink() {
    if (_resultUrl == null) return;
    Clipboard.setData(ClipboardData(text: _resultUrl!));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('链接已复制'), duration: Duration(seconds: 1)),
    );
  }

  void _showSettings() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 36, height: 4, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2))),
              const SizedBox(height: 20),
              Text('设置', style: Theme.of(ctx).textTheme.titleLarge),
              const SizedBox(height: 24),
              _settingRow(
                ctx,
                icon: Icons.download,
                title: '自动下载',
                subtitle: '提取成功后自动下载视频',
                value: _autoDownload,
                onChanged: (v) {
                  setState(() => _autoDownload = v);
                  setSheetState(() {});
                },
              ),
              const Divider(height: 32),
              _settingRow(
                ctx,
                icon: Icons.link,
                title: '展示链接',
                subtitle: '显示提取到的无水印链接',
                value: _showLink,
                onChanged: (v) {
                  setState(() => _showLink = v);
                  setSheetState(() {});
                },
              ),
              const Divider(height: 32),
              _settingRow(
                ctx,
                icon: Icons.photo_album,
                title: '存入相册',
                subtitle: '下载后自动保存到系统相册',
                value: _saveToAlbum,
                onChanged: (v) {
                  setState(() => _saveToAlbum = v);
                  setSheetState(() {});
                },
              ),
              const Divider(height: 32),
              _buildSettingPath(ctx, setSheetState),
            ],
          ),
        ),
      ),
    );
  }

  Widget _settingRow(
    BuildContext ctx, {
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    final cs = Theme.of(ctx).colorScheme;
    return Row(
      children: [
        Icon(icon, color: cs.primary, size: 22),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
              Text(subtitle, style: TextStyle(fontSize: 13, color: cs.outline)),
            ],
          ),
        ),
        Switch.adaptive(value: value, onChanged: onChanged),
      ],
    );
  }

  Widget _buildSettingPath(BuildContext ctx, StateSetter setSheetState) {
    final cs = Theme.of(ctx).colorScheme;
    return Row(
      children: [
        Icon(Icons.folder, color: cs.primary, size: 22),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('保存位置', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
              Text('下载后视频存放的目录', style: TextStyle(fontSize: 13, color: cs.outline)),
            ],
          ),
        ),
        SegmentedButton<SavePath>(
          segments: const [
            ButtonSegment(value: SavePath.temp, label: Text('临时')),
            ButtonSegment(value: SavePath.documents, label: Text('文档')),
          ],
          selected: {_savePath},
          onSelectionChanged: (v) {
            setState(() => _savePath = v.first);
            setSheetState(() {});
          },
          style: const ButtonStyle(
            visualDensity: VisualDensity.compact,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _inputController.dispose();
    _inputFocus.dispose();
    _disposeVideoController();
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
            icon: const Icon(Icons.settings_outlined, color: Colors.white),
            onPressed: _showSettings,
            tooltip: '设置',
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
              style: const TextStyle(fontSize: 13),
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
              onSubmitted: (_) => _extractVideo(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExtractButton(ThemeData theme, ColorScheme cs) {
    final isWorking = _status == VidStatus.extracting || _status == VidStatus.downloading;
    return Center(
      child: SizedBox(
        width: 200,
        height: 48,
        child: ElevatedButton(
          onPressed: isWorking ? null : _extractVideo,
          style: ElevatedButton.styleFrom(
            backgroundColor: cs.primary,
            foregroundColor: cs.onPrimary,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            elevation: 0,
          ),
          child: const Text('提取', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        ),
      ),
    );
  }

  Widget _buildStatusCard(ThemeData theme, ColorScheme cs) {
    switch (_status) {
      case VidStatus.extracting:
        return _progressCard('正在解析视频链接...', cs);
      case VidStatus.extracted:
        return _extractedCard(theme, cs);
      case VidStatus.downloading:
        return _extractedCard(theme, cs);
      case VidStatus.downloaded:
        return _downloadedCard(theme, cs);
      case VidStatus.failed:
        return _failedCard(theme, cs);
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _progressCard(String message, ColorScheme cs) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Row(
          children: [
            SizedBox(height: 24, width: 24, child: CircularProgressIndicator(strokeWidth: 2.5, color: cs.primary)),
            const SizedBox(width: 16),
            Text(message, style: const TextStyle(fontSize: 15)),
          ],
        ),
      ),
    );
  }

  Widget _extractedCard(ThemeData theme, ColorScheme cs) {
    final isDling = _status == VidStatus.downloading;
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: isDling ? Colors.orange.withValues(alpha: 0.4) : Colors.green.withValues(alpha: 0.4)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(isDling ? Icons.hourglass_top : Icons.check_circle, color: isDling ? Colors.orange[700] : Colors.green[700], size: 20),
                const SizedBox(width: 8),
                Text(
                  isDling ? '下载中...' : '提取成功',
                  style: TextStyle(fontWeight: FontWeight.w600, color: isDling ? Colors.orange[700] : Colors.green[700], fontSize: 15),
                ),
              ],
            ),
            if (_showLink && _resultUrl != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: cs.surfaceContainerHighest.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 80),
                  child: SingleChildScrollView(
                    child: SelectableText(_resultUrl!, style: const TextStyle(fontSize: 13, height: 1.4)),
                  ),
                ),
              ),
            ],
            if (isDling) ...[
              const SizedBox(height: 12),
              LinearProgressIndicator(color: cs.primary, backgroundColor: cs.surfaceContainerHighest),
            ],
            if (!isDling && _showLink) ...[
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(child: _actionBtn(icon: Icons.copy, label: '复制链接', color: cs.primary, onTap: _copyLink)),
                  if (!_autoDownload) ...[
                    const SizedBox(width: 12),
                    Expanded(child: _actionBtn(icon: Icons.download, label: '下载视频', color: Colors.teal, onTap: () => _downloadVideo(_resultUrl!))),
                  ],
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _downloadedCard(ThemeData theme, ColorScheme cs) {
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
            if (_videoInitialized && _videoController != null) ...[
              const SizedBox(height: 12),
              GestureDetector(
                onTap: () {
                  if (_videoController!.value.isPlaying) {
                    _videoController!.pause();
                  } else {
                    _videoController!.play();
                  }
                  setState(() {});
                },
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      AspectRatio(
                        aspectRatio: _videoController!.value.aspectRatio,
                        child: VideoPlayer(_videoController!),
                      ),
                      if (!_videoController!.value.isPlaying)
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.5),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            _videoController!.value.isCompleted ? Icons.replay : Icons.play_arrow,
                            color: Colors.white,
                            size: 36,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ] else if (_videoThumbnail != null) ...[
              const SizedBox(height: 12),
              GestureDetector(
                onTap: () => _playVideoDirect(_downloadedFilePath!),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Image.memory(_videoThumbnail!, width: double.infinity, height: 200, fit: BoxFit.cover),
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.5),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.play_arrow, color: Colors.white, size: 36),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            if (_videoInitialized) ...[
              const SizedBox(height: 8),
              VideoProgressIndicator(_videoController!, allowScrubbing: true, colors: const VideoProgressColors(playedColor: Color(0xFF7C4DFF), bufferedColor: Color(0x337C4DFF), backgroundColor: Color(0x1A7C4DFF))),
              const SizedBox(height: 8),
              Row(
                children: [0.5, 1.0, 1.5, 2.0].map((speed) {
                  final selected = _playbackSpeed == speed;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: GestureDetector(
                      onTap: () {
                        _videoController!.setPlaybackSpeed(speed);
                        setState(() => _playbackSpeed = speed);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: selected ? const Color(0xFF7C4DFF) : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: selected ? const Color(0xFF7C4DFF) : Colors.grey.shade400),
                        ),
                        child: Text('${speed}x', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: selected ? Colors.white : Colors.grey.shade600)),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
            if (_showLink && _resultUrl != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: cs.surfaceContainerHighest.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 80),
                  child: SingleChildScrollView(
                    child: SelectableText(_resultUrl!, style: const TextStyle(fontSize: 13, height: 1.4)),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: _actionBtn(icon: Icons.share, label: '分享', color: cs.primary, onTap: _shareVideo)),
                const SizedBox(width: 8),
                Expanded(child: _actionBtn(icon: Icons.play_arrow, label: '播放', color: Colors.teal, onTap: () => _playVideo(_downloadedFilePath!))),
                if (_showLink) ...[
                  const SizedBox(width: 8),
                  Expanded(child: _actionBtn(icon: Icons.copy, label: '复制', color: Colors.blueGrey, onTap: _copyLink)),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _failedCard(ThemeData theme, ColorScheme cs) {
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
            if (_resultUrl != null && _showLink) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: cs.surfaceContainerHighest.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 80),
                  child: SingleChildScrollView(
                    child: SelectableText(_resultUrl!, style: const TextStyle(fontSize: 13, height: 1.4)),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _actionBtn(icon: Icons.copy, label: '复制链接', color: cs.primary, onTap: _copyLink),
            ],
          ],
        ),
      ),
    );
  }

  Widget _actionBtn({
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

}
