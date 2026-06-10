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

import 'package:clear_video/theme/mei_colors.dart';
import 'package:clear_video/theme/mei_spacing.dart';
import 'package:clear_video/theme/mei_radius.dart';
import 'package:clear_video/theme/mei_typography.dart';
import 'package:clear_video/theme/mei_shadows.dart';
import 'package:clear_video/theme/mei_components.dart';
import 'package:clear_video/utils/video_utils.dart';
import 'privacy_policy_screen.dart';

enum VidStatus { idle, extracting, extracted, downloading, downloaded, failed }
enum SavePath { temp, documents }

class VideoExtractorScreen extends StatefulWidget {
  const VideoExtractorScreen({super.key});

  @override
  State<VideoExtractorScreen> createState() => _VideoExtractorScreenState();
}

class _VideoExtractorScreenState extends State<VideoExtractorScreen> with WidgetsBindingObserver {
  final TextEditingController _inputController = TextEditingController();
  final FocusNode _inputFocus = FocusNode();
  String? _lastClipboardData;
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
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: const EdgeInsets.fromLTRB(MeiSpacing.xl, MeiSpacing.md, MeiSpacing.xl, MeiSpacing.unit8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 36, height: 4, decoration: BoxDecoration(color: MeiNeutral.v300, borderRadius: MeiRadius.full)),
              const SizedBox(height: MeiSpacing.xl),
              Text('设置', style: MeiTextStyle.h4.copyWith(color: MeiLight.textPrimary)),
              const SizedBox(height: MeiSpacing.xl),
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
              const Divider(height: MeiSpacing.unit8),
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
              const Divider(height: MeiSpacing.unit8),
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
              const Divider(height: MeiSpacing.unit8),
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
        const SizedBox(width: MeiSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: MeiTextStyle.base.copyWith(fontWeight: MeiFontWeight.medium)),
              Text(subtitle, style: MeiTextStyle.sm.copyWith(color: MeiLight.textTertiary)),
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
        const SizedBox(width: MeiSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('保存位置', style: MeiTextStyle.base.copyWith(fontWeight: MeiFontWeight.medium)),
              Text('下载后视频存放的目录', style: MeiTextStyle.sm.copyWith(color: MeiLight.textTertiary)),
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
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // 启动时检查剪贴板
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkClipboard());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _inputController.dispose();
    _inputFocus.dispose();
    _disposeVideoController();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkClipboard();
    }
  }

  Future<void> _checkClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim();

    if (text == null || text.isEmpty || text == _lastClipboardData) return;
    
    // 简单的链接识别逻辑 (支持常见短视频平台链接特征)
    final hasLink = text.contains('v.douyin.com') || 
                   text.contains('douyin.com') || 
                   text.contains('kuaishou.com') ||
                   text.contains('http');

    if (hasLink) {
      _lastClipboardData = text;
      if (!mounted) return;
      
      _showClipboardPrompt(text);
    }
  }

  void _showClipboardPrompt(String link) {
    // 简单的文案清洗：只保留可能的标题部分或纯链接
    String displayLink = link;
    if (link.contains('【') && link.contains('】')) {
      final startIndex = link.indexOf('【');
      final endIndex = link.lastIndexOf('https://');
      if (endIndex > startIndex) {
        displayLink = link.substring(startIndex, endIndex).trim();
      }
    }

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Container(
        padding: EdgeInsets.fromLTRB(
          MeiSpacing.xl,
          MeiSpacing.md,
          MeiSpacing.xl,
          MediaQuery.of(ctx).padding.bottom + MeiSpacing.xl, // 增加底部安全距离
        ),
        decoration: BoxDecoration(
          color: Theme.of(ctx).cardColor,
          borderRadius: MeiRadius.only(topLeft: 28, topRight: 28),
          boxShadow: MeiShadow.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 更明显的 Handle
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: MeiNeutral.v300,
                borderRadius: MeiRadius.full,
              ),
            ),
            const SizedBox(height: MeiSpacing.xl),
            // 缩小图标以节省空间
            const Icon(Icons.content_paste_search_rounded, size: 40, color: MeiPrimary.v500),
            const SizedBox(height: MeiSpacing.md),
            Text('检测到视频链接', style: MeiTextStyle.h4),
            const SizedBox(height: MeiSpacing.xs),
            Text(
              '是否立即解析剪贴板内容？',
              style: MeiTextStyle.sm.copyWith(color: MeiNeutral.v500),
            ),
            const SizedBox(height: MeiSpacing.lg),
            // 精简后的预览框
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(MeiSpacing.md),
              decoration: BoxDecoration(
                color: MeiNeutral.v50,
                borderRadius: MeiRadius.lg,
                border: Border.all(color: MeiNeutral.v100),
              ),
              child: Text(
                displayLink,
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: MeiTextStyle.sm.copyWith(
                  color: MeiNeutral.v700,
                  fontWeight: MeiFontWeight.medium,
                ),
              ),
            ),
            const SizedBox(height: MeiSpacing.xl),
            Row(
              children: [
                Expanded(
                  child: MeiButton(
                    label: '忽略',
                    isPrimary: false,
                    color: MeiNeutral.v500,
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ),
                const SizedBox(width: MeiSpacing.md),
                Expanded(
                  child: MeiButton(
                    label: '立即解析',
                    onPressed: () {
                      Navigator.pop(ctx);
                      _inputController.text = link;
                      _extractVideo();
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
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
                padding: const EdgeInsets.fromLTRB(MeiSpacing.xl, 0, MeiSpacing.xl, MeiSpacing.unit8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: MeiSpacing.sm),
                    _buildInputCard(theme, cs),
                    const SizedBox(height: MeiSpacing.lg),
                    _buildExtractButton(theme, cs),
                    if (_errorMessage != null && _status == VidStatus.failed) ...[
                      const SizedBox(height: MeiSpacing.md),
                      Text(_errorMessage!, style: MeiTextStyle.base.copyWith(color: MeiSemantic.error), textAlign: TextAlign.center),
                    ],
                    if (_status != VidStatus.idle) ...[
                      const SizedBox(height: MeiSpacing.xl),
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
      padding: const EdgeInsets.fromLTRB(MeiSpacing.xl, MeiSpacing.lg, MeiSpacing.xl, MeiSpacing.xl),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [MeiPrimary.v500, MeiPurple.v500],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: MeiRadius.only(bottomLeft: 28, bottomRight: 28),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('清影', style: MeiTextStyle.h1.copyWith(color: MeiLight.textInverse)),
                const SizedBox(height: MeiSpacing.xs),
                Text('短视频无水印提取', style: MeiTextStyle.base.copyWith(color: MeiLight.textInverse.withValues(alpha: 0.85))),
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
      child: Padding(
        padding: const EdgeInsets.all(MeiSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.link, size: 20, color: cs.primary),
                const SizedBox(width: MeiSpacing.sm),
                Text('粘贴视频链接', style: MeiTextStyle.base.copyWith(color: MeiLight.textPrimary, fontWeight: MeiFontWeight.semibold)),
                const Spacer(),
                Text('支持抖音等平台', style: MeiTextStyle.xs.copyWith(color: MeiLight.textTertiary)),
              ],
            ),
            const SizedBox(height: MeiSpacing.md),
            TextField(
              controller: _inputController,
              focusNode: _inputFocus,
              decoration: InputDecoration(
                hintText: 'https://v.douyin.com/xxxxxx/',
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
      child: Padding(
        padding: const EdgeInsets.all(MeiSpacing.xl),
        child: Row(
          children: [
            SizedBox(height: 24, width: 24, child: CircularProgressIndicator(strokeWidth: 2.5, color: cs.primary)),
            const SizedBox(width: MeiSpacing.lg),
            Text(message, style: MeiTextStyle.base),
          ],
        ),
      ),
    );
  }

  Widget _extractedCard(ThemeData theme, ColorScheme cs) {
    final isDling = _status == VidStatus.downloading;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(MeiSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _statusBadge(
              icon: isDling ? Icons.hourglass_top : Icons.check_circle,
              label: isDling ? '下载中...' : '提取成功',
              color: isDling ? MeiSemantic.warning : MeiSemantic.success,
              bgColor: isDling ? MeiSemantic.warningLight : MeiSemantic.successLight,
            ),
            if (_showLink && _resultUrl != null) ...[
              const SizedBox(height: MeiSpacing.md),
              _longTextContainer(),
            ],
            if (isDling) ...[
              const SizedBox(height: MeiSpacing.md),
              LinearProgressIndicator(color: cs.primary, backgroundColor: cs.surfaceContainerHighest),
            ],
            if (!isDling && _showLink) ...[
              const SizedBox(height: MeiSpacing.lg),
              Row(
                children: [
                  Expanded(child: _actionBtn(icon: Icons.copy, label: '复制链接', color: cs.primary, onTap: _copyLink)),
                  if (!_autoDownload) ...[
                    const SizedBox(width: MeiSpacing.md),
                    Expanded(child: _actionBtn(icon: Icons.download, label: '下载视频', color: MeiBlue.v500, onTap: () => _downloadVideo(_resultUrl!))),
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
      child: Padding(
        padding: const EdgeInsets.all(MeiSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _statusBadge(
              icon: Icons.check_circle,
              label: '已保存至相册',
              color: MeiSemantic.success,
              bgColor: MeiSemantic.successLight,
            ),
            if (_videoInitialized && _videoController != null) ...[
              const SizedBox(height: MeiSpacing.md),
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
                  borderRadius: MeiRadius.md,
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
                            color: MeiNeutral.v900.withValues(alpha: 0.5),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            _videoController!.value.isCompleted ? Icons.replay : Icons.play_arrow,
                            color: MeiLight.textInverse,
                            size: 36,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ] else if (_videoThumbnail != null) ...[
              const SizedBox(height: MeiSpacing.md),
              GestureDetector(
                onTap: () => _playVideoDirect(_downloadedFilePath!),
                child: ClipRRect(
                  borderRadius: MeiRadius.md,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Image.memory(_videoThumbnail!, width: double.infinity, height: 200, fit: BoxFit.cover),
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: MeiNeutral.v900.withValues(alpha: 0.5),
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
              const SizedBox(height: MeiSpacing.sm),
              VideoProgressIndicator(_videoController!, allowScrubbing: true, colors: const VideoProgressColors(playedColor: Color(0xFF6C5CE7), bufferedColor: Color(0x336C5CE7), backgroundColor: Color(0x1A6C5CE7))),
              const SizedBox(height: MeiSpacing.sm),
              Row(
                children: [0.5, 1.0, 1.5, 2.0].map((speed) {
                  final selected = _playbackSpeed == speed;
                  return Padding(
                    padding: const EdgeInsets.only(right: MeiSpacing.sm),
                    child: GestureDetector(
                      onTap: () {
                        _videoController!.setPlaybackSpeed(speed);
                        setState(() => _playbackSpeed = speed);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: MeiSpacing.md, vertical: MeiSpacing.xs),
                        decoration: BoxDecoration(
                          color: selected ? MeiPrimary.v500 : Colors.transparent,
                          borderRadius: MeiRadius.md,
                          border: Border.all(color: selected ? MeiPrimary.v500 : MeiNeutral.v400),
                        ),
                        child: Text('${speed}x', style: MeiTextStyle.xs.copyWith(fontWeight: MeiFontWeight.semibold, color: selected ? MeiLight.textInverse : MeiNeutral.v500)),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
            if (_showLink && _resultUrl != null) ...[
              const SizedBox(height: MeiSpacing.md),
              _longTextContainer(),
            ],
            const SizedBox(height: MeiSpacing.lg),
            Row(
              children: [
                Expanded(child: _actionBtn(icon: Icons.share, label: '分享', color: cs.primary, onTap: _shareVideo)),
                const SizedBox(width: MeiSpacing.sm),
                Expanded(child: _actionBtn(icon: Icons.play_arrow, label: '播放', color: MeiBlue.v500, onTap: () => _playVideo(_downloadedFilePath!))),
                if (_showLink) ...[
                  const SizedBox(width: MeiSpacing.sm),
                  Expanded(child: _actionBtn(icon: Icons.copy, label: '复制', color: cs.primary, onTap: _copyLink)),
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
      child: Padding(
        padding: const EdgeInsets.all(MeiSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _statusBadge(
              icon: Icons.error_outline,
              label: '处理失败',
              color: MeiSemantic.error,
              bgColor: MeiSemantic.errorLight,
            ),
            if (_resultUrl != null && _showLink) ...[
              const SizedBox(height: MeiSpacing.md),
              _longTextContainer(),
            ],
            if (_showLink && _resultUrl != null) ...[
              const SizedBox(height: MeiSpacing.md),
              _actionBtn(icon: Icons.copy, label: '复制链接', color: cs.primary, onTap: _copyLink),
            ],
          ],
        ),
      ),
    );
  }

  Widget _longTextContainer() {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(MeiSpacing.md),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: MeiRadius.md,
        border: Border.all(color: cs.outlineVariant),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 80),
        child: SingleChildScrollView(
          child: SelectableText(_resultUrl!, style: MeiTextStyle.monoSm.copyWith(height: 1.4, color: cs.onSurface)),
        ),
      ),
    );
  }

  Widget _statusBadge({
    required IconData icon,
    required String label,
    required Color color,
    required Color bgColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: MeiSpacing.sm, vertical: MeiSpacing.xs),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: MeiRadius.md,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: MeiSpacing.xs),
          Text(label, style: MeiTextStyle.sm.copyWith(fontWeight: MeiFontWeight.semibold, color: color)),
        ],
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
        color: Colors.transparent,
        borderRadius: MeiRadius.md,
        child: InkWell(
          onTap: onTap,
          borderRadius: MeiRadius.md,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: MeiSpacing.sm),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 18, color: color),
                const SizedBox(width: MeiSpacing.xs),
                Text(label, style: TextStyle(color: color, fontWeight: MeiFontWeight.medium, fontSize: MeiFontSize.sm)),
              ],
            ),
          ),
        ),
      ),
    );
  }

}
