import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:gal/gal.dart';
import 'package:mei_clear/theme/mei_colors.dart';
import 'package:mei_clear/theme/mei_spacing.dart';
import 'package:mei_clear/theme/mei_radius.dart';
import 'package:mei_clear/theme/mei_typography.dart';

class CompressPage extends StatefulWidget {
  const CompressPage({super.key});

  @override
  State<CompressPage> createState() => _CompressPageState();
}

class _CompressPageState extends State<CompressPage> {
  final _picker = ImagePicker();
  File? _original;
  File? _compressed;
  int _quality = 70;
  bool _processing = false;
  bool _saving = false;

  Future<void> _pickImage() async {
    final x = await _picker.pickImage(source: ImageSource.gallery, imageQuality: null);
    if (x == null) return;
    setState(() {
      _original = File(x.path);
      _compressed = null;
    });
    _compress();
  }

  Future<void> _compress() async {
    if (_original == null) return;
    setState(() => _processing = true);
    try {
      final dir = await getTemporaryDirectory();
      final outPath = '${dir.path}/compress_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final result = await FlutterImageCompress.compressAndGetFile(
        _original!.path,
        outPath,
        quality: _quality,
      );
      if (result != null) {
        setState(() {
          _compressed = File(result.path);
          _processing = false;
        });
      }
    } catch (_) {
      setState(() => _processing = false);
    }
  }

  Future<void> _saveToGallery() async {
    if (_compressed == null) return;
    setState(() => _saving = true);
    try {
      final hasAccess = await Gal.hasAccess();
      if (!hasAccess) {
        await Gal.requestAccess();
      }
      await Gal.putImage(_compressed!.path);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('已成功保存至系统相册'),
            backgroundColor: MeiSemantic.success,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('保存失败: $e'),
            backgroundColor: MeiSemantic.error,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Future<void> _share() async {
    if (_compressed == null) return;
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(_compressed!.path)],
        text: '压缩图片',
      ),
    );
  }

  String _fmt(int bytes) {
    if (bytes < 1024) return '${bytes}B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)}KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)}MB';
  }

  void _reset() {
    setState(() {
      _original = null;
      _compressed = null;
      _quality = 70;
    });
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final hasOriginal = _original != null;
    final hasCompressed = _compressed != null;
    return Scaffold(
      appBar: AppBar(
        title: const Text('图片压缩'),
        actions: [
          if (hasOriginal || hasCompressed)
            IconButton(
              icon: const Icon(Icons.refresh),
              tooltip: '重置',
              onPressed: _reset,
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(MeiSpacing.lg, MeiSpacing.lg, MeiSpacing.lg, 60),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_original == null) ...[
              SizedBox(
                height: 200,
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.image_outlined, size: 64, color: MeiLight.textTertiary),
                      const SizedBox(height: MeiSpacing.md),
                      Text('选择一张图片开始压缩', style: MeiTextStyle.base.copyWith(color: MeiLight.textSecondary)),
                      const SizedBox(height: MeiSpacing.xl),
                      FilledButton.icon(
                        onPressed: _pickImage,
                        icon: const Icon(Icons.add_photo_alternate_outlined),
                        label: const Text('选择图片'),
                      ),
                    ],
                  ),
                ),
              ),
            ] else ...[
              _previewCard('原图', _original!, cs),
              const SizedBox(height: MeiSpacing.md),
              Row(
                children: [
                  Text('压缩质量', style: MeiTextStyle.base.copyWith(fontWeight: MeiFontWeight.medium)),
                  const Spacer(),
                  Text('${_quality}%', style: MeiTextStyle.base.copyWith(fontWeight: MeiFontWeight.semibold, color: cs.primary)),
                ],
              ),
              Slider(
                value: _quality.toDouble(),
                min: 10,
                max: 100,
                divisions: 9,
                label: '$_quality%',
                onChanged: (v) {
                  setState(() => _quality = v.round());
                  _compress();
                },
              ),
              if (_processing)
                const Center(child: Padding(padding: EdgeInsets.all(MeiSpacing.lg), child: CircularProgressIndicator()))
              else if (_compressed != null) ...[
                _previewCard('压缩后', _compressed!, cs),
                const SizedBox(height: MeiSpacing.lg),
                Row(
                  children: [
                    Expanded(
                      child: _actionBtn(
                        icon: _saving ? Icons.hourglass_bottom : Icons.save_alt,
                        label: _saving ? '正在保存...' : '保存至相册',
                        color: cs.primary,
                        onTap: _saving ? null : _saveToGallery,
                      ),
                    ),
                    const SizedBox(width: MeiSpacing.sm),
                    Expanded(
                      child: _actionBtn(
                        icon: Icons.share,
                        label: '分享',
                        color: MeiBlue.v500,
                        onTap: _share,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: MeiSpacing.sm),
                _actionBtn(
                  icon: Icons.refresh,
                  label: '选择其他图片',
                  color: MeiLight.textSecondary,
                  onTap: _pickImage,
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _previewCard(String label, File file, ColorScheme cs) {
    final bytes = file.lengthSync();
    return Card(
      elevation: 0,
      color: MeiLight.bgElevated,
      shape: RoundedRectangleBorder(
        borderRadius: MeiRadius.md,
        side: BorderSide(color: MeiLight.borderDefault, width: 1),
      ),
      child: Padding(
        padding: const EdgeInsets.all(MeiSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(label, style: MeiTextStyle.sm.copyWith(fontWeight: MeiFontWeight.semibold, color: MeiLight.textPrimary)),
                const Spacer(),
                Text(_fmt(bytes), style: MeiTextStyle.sm.copyWith(color: MeiLight.textSecondary)),
              ],
            ),
            const SizedBox(height: MeiSpacing.sm),
            ClipRRect(
              borderRadius: MeiRadius.md,
              child: Image.file(
                file,
                width: double.infinity,
                height: 200,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _actionBtn({required IconData icon, required String label, required Color color, VoidCallback? onTap}) {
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
            decoration: BoxDecoration(
              border: Border.all(color: color.withValues(alpha: 0.2)),
              borderRadius: MeiRadius.md,
            ),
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
