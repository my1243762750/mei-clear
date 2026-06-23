import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:mei_clear/theme/mei_colors.dart';
import 'package:mei_clear/theme/mei_spacing.dart';
import 'package:mei_clear/theme/mei_radius.dart';
import 'package:mei_clear/theme/mei_typography.dart';

class CropPage extends StatefulWidget {
  const CropPage({super.key});
  @override
  State<CropPage> createState() => _CropPageState();
}

class _CropPageState extends State<CropPage> {
  final _picker = ImagePicker();
  File? _original;
  File? _cropped;
  String _ratio = 'free';
  final TransformationController _transformCtrl = TransformationController();

  static const _ratios = ['free', '1:1', '4:3', '16:9', '3:2'];

  Future<void> _pickImage() async {
    final x = await _picker.pickImage(source: ImageSource.gallery, imageQuality: null);
    if (x == null) return;
    setState(() {
      _original = File(x.path);
      _cropped = null;
    });
    _transformCtrl.value = Matrix4.identity();
  }

  Future<void> _doCrop() async {
    if (_original == null) return;
    try {
      final bytes = await _original!.readAsBytes();
      final src = img.decodeImage(bytes);
      if (src == null) return;

      // Determine crop rect from the transformation
      final matrix = _transformCtrl.value;
      final translation = Offset(matrix.getTranslation().x, matrix.getTranslation().y);
      final scale = matrix.getMaxScaleOnAxis();

      // The visible area in original image coordinates
      final w = _cropSize.width;
      final h = _cropSize.height;
      final originX = (-translation.dx) / scale;
      final originY = (-translation.dy) / scale;
      final cropW = w / scale;
      final cropH = h / scale;

      final cx = max(0, originX).round();
      final cy = max(0, originY).round();
      final cw = min(cropW, src.width - cx).round();
      final ch = min(cropH, src.height - cy).round();

      if (cw <= 0 || ch <= 0) return;

      final cropped = img.copyCrop(src, x: cx, y: cy, width: cw, height: ch);
      final outBytes = img.encodeJpg(cropped, quality: 95);
      final dir = await getTemporaryDirectory();
      final outPath = '${dir.path}/cropped_${DateTime.now().millisecondsSinceEpoch}.jpg';
      await File(outPath).writeAsBytes(outBytes);
      setState(() => _cropped = File(outPath));
    } catch (_) {}
  }

  Future<void> _share() async {
    if (_cropped == null) return;
    await Share.shareXFiles([XFile(_cropped!.path)], text: '裁剪图片');
  }

  Size get _cropSize {
    final w = 300.0;
    switch (_ratio) {
      case '1:1': return const Size(300, 300);
      case '4:3': return Size(w, w * 3 / 4);
      case '16:9': return Size(w, w * 9 / 16);
      case '3:2': return Size(w, w * 2 / 3);
      default: return Size(w, w);
    }
  }

  @override
  void dispose() {
    _transformCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('图片裁剪')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(MeiSpacing.lg, MeiSpacing.lg, MeiSpacing.lg, 60),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_original == null) ...[
              SizedBox(height: 200, child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.crop_outlined, size: 64, color: MeiLight.textTertiary),
                    const SizedBox(height: MeiSpacing.md),
                    Text('选择一张图片开始裁剪', style: MeiTextStyle.base.copyWith(color: MeiLight.textSecondary)),
                    const SizedBox(height: MeiSpacing.xl),
                    FilledButton.icon(
                      onPressed: _pickImage,
                      icon: const Icon(Icons.add_photo_alternate_outlined),
                      label: const Text('选择图片'),
                    ),
                  ],
                ),
              )),
            ] else ...[
              // Aspect ratio selector
              Wrap(
                spacing: MeiSpacing.sm,
                runSpacing: MeiSpacing.sm,
                children: _ratios.map((r) {
                  final selected = _ratio == r;
                  return ChoiceChip(
                    label: Text(r, style: MeiTextStyle.sm),
                    selected: selected,
                    onSelected: (_) => setState(() => _ratio = r),
                  );
                }).toList(),
              ),
              const SizedBox(height: MeiSpacing.md),
              // Crop area
              Center(
                child: ClipRRect(
                  borderRadius: MeiRadius.md,
                  child: SizedBox(
                    width: _cropSize.width,
                    height: _cropSize.height,
                    child: Stack(
                      children: [
                        InteractiveViewer(
                          transformationController: _transformCtrl,
                          minScale: 0.5,
                          maxScale: 4,
                          child: Image.file(_original!, fit: BoxFit.contain),
                        ),
                        // Dark mask overlay
                        IgnorePointer(
                          child: Container(color: Colors.black.withValues(alpha: 0.3)),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: MeiSpacing.md),
              Row(
                children: [
                  Expanded(child: _actionBtn(icon: Icons.crop, label: '裁剪', color: cs.primary, onTap: _doCrop)),
                  const SizedBox(width: MeiSpacing.sm),
                  Expanded(child: _actionBtn(icon: Icons.refresh, label: '重新选择', color: MeiBlue.v500, onTap: _pickImage)),
                ],
              ),
              if (_cropped != null) ...[
                const SizedBox(height: MeiSpacing.lg),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(MeiSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('裁剪结果', style: MeiTextStyle.sm.copyWith(fontWeight: MeiFontWeight.semibold)),
                        const SizedBox(height: MeiSpacing.sm),
                        ClipRRect(
                          borderRadius: MeiRadius.md,
                          child: Image.file(_cropped!, width: double.infinity, height: 200, fit: BoxFit.contain),
                        ),
                        const SizedBox(height: MeiSpacing.sm),
                        _actionBtn(icon: Icons.share, label: '分享', color: cs.primary, onTap: _share),
                      ],
                    ),
                  ),
                ),
              ],
            ],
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
