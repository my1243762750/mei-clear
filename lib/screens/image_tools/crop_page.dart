import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:share_plus/share_plus.dart';
import 'package:gal/gal.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';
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
  String _cropStyle = 'rectangle'; // 'rectangle' or 'circle'
  bool _saving = false;

  Future<void> _pickImage() async {
    final x = await _picker.pickImage(source: ImageSource.gallery, imageQuality: null);
    if (x == null) return;
    setState(() {
      _original = File(x.path);
      _cropped = null;
    });
    // Immediately invoke the cropper after picking the image
    await _cropImage(x.path);
  }

  Future<void> _cropImage(String path) async {
    final isCircle = _cropStyle == 'circle';
    final croppedFile = await ImageCropper().cropImage(
      sourcePath: path,
      aspectRatio: isCircle ? const CropAspectRatio(ratioX: 1, ratioY: 1) : null,
      uiSettings: [
        AndroidUiSettings(
          toolbarTitle: '裁剪图片',
          toolbarColor: MeiBlue.v500,
          toolbarWidgetColor: Colors.white,
          initAspectRatio: isCircle ? CropAspectRatioPreset.square : CropAspectRatioPreset.original,
          lockAspectRatio: isCircle,
          activeControlsWidgetColor: MeiBlue.v500,
          cropStyle: isCircle ? CropStyle.circle : CropStyle.rectangle,
          showCropGrid: !isCircle,
          cropFrameColor: isCircle ? Colors.transparent : null,
          aspectRatioPresets: isCircle
              ? [CropAspectRatioPreset.square]
              : [
                  CropAspectRatioPreset.original,
                  CropAspectRatioPreset.square,
                  CropAspectRatioPreset.ratio3x2,
                  CropAspectRatioPreset.ratio4x3,
                  CropAspectRatioPreset.ratio16x9,
                ],
        ),
        IOSUiSettings(
          title: '裁剪图片',
          aspectRatioLockEnabled: isCircle,
          doneButtonTitle: '完成',
          cancelButtonTitle: '取消',
          cropStyle: isCircle ? CropStyle.circle : CropStyle.rectangle,
          aspectRatioPresets: isCircle
              ? [CropAspectRatioPreset.square]
              : [
                  CropAspectRatioPreset.original,
                  CropAspectRatioPreset.square,
                  CropAspectRatioPreset.ratio3x2,
                  CropAspectRatioPreset.ratio4x3,
                  CropAspectRatioPreset.ratio16x9,
                ],
        ),
      ],
    );

    if (croppedFile != null) {
      if (isCircle) {
        try {
          final processedPath = await _processCircleCrop(croppedFile.path);
          setState(() {
            _cropped = File(processedPath);
          });
        } catch (e) {
          // 圆形处理失败时提示用户，不要静默回退到矩形
          setState(() {
            _cropped = File(croppedFile.path);
          });
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('圆形处理失败: $e'),
                backgroundColor: MeiSemantic.error,
              ),
            );
          }
        }
      } else {
        setState(() {
          _cropped = File(croppedFile.path);
        });
      }
    }
  }

  Future<String> _processCircleCrop(String inputPath) async {
    final bytes = await File(inputPath).readAsBytes();
    var src = img.decodeImage(bytes);
    if (src == null) throw Exception('无法解码图片');

    // JPEG 只有 3 通道 (RGB)，必须转为 4 通道 (RGBA) 才能支持透明
    if (src.numChannels < 4) {
      src = src.convert(numChannels: 4);
    }

    final circleImage = img.copyCropCircle(src);
    final pngBytes = img.encodePng(circleImage);

    final dir = await getTemporaryDirectory();
    final outPath = '${dir.path}/circle_${DateTime.now().millisecondsSinceEpoch}.png';
    await File(outPath).writeAsBytes(pngBytes);
    return outPath;
  }

  Future<void> _saveToGallery() async {
    if (_cropped == null) return;
    setState(() => _saving = true);
    try {
      final hasAccess = await Gal.hasAccess();
      if (!hasAccess) {
        await Gal.requestAccess();
      }
      await Gal.putImage(_cropped!.path);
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
    if (_cropped == null) return;
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(_cropped!.path)],
        text: '裁剪图片',
      ),
    );
  }

  Widget _cropShapeSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '裁剪方式',
          style: MeiTextStyle.sm.copyWith(fontWeight: MeiFontWeight.semibold, color: MeiLight.textSecondary),
        ),
        const SizedBox(height: MeiSpacing.xs),
        Row(
          children: [
            ChoiceChip(
              showCheckmark: false,
              avatar: Icon(
                Icons.crop_square,
                size: 16,
                color: _cropStyle == 'rectangle' ? Colors.white : MeiLight.textSecondary,
              ),
              label: Text(
                '矩形裁剪',
                style: MeiTextStyle.sm.copyWith(
                  color: _cropStyle == 'rectangle' ? Colors.white : MeiLight.textSecondary,
                  fontWeight: _cropStyle == 'rectangle' ? MeiFontWeight.semibold : MeiFontWeight.regular,
                ),
              ),
              selected: _cropStyle == 'rectangle',
              selectedColor: MeiBlue.v500,
              onSelected: (selected) {
                if (selected) setState(() => _cropStyle = 'rectangle');
              },
            ),
            const SizedBox(width: MeiSpacing.sm),
            ChoiceChip(
              showCheckmark: false,
              avatar: Icon(
                Icons.circle_outlined,
                size: 16,
                color: _cropStyle == 'circle' ? Colors.white : MeiLight.textSecondary,
              ),
              label: Text(
                '圆形裁剪',
                style: MeiTextStyle.sm.copyWith(
                  color: _cropStyle == 'circle' ? Colors.white : MeiLight.textSecondary,
                  fontWeight: _cropStyle == 'circle' ? MeiFontWeight.semibold : MeiFontWeight.regular,
                ),
              ),
              selected: _cropStyle == 'circle',
              selectedColor: MeiBlue.v500,
              onSelected: (selected) {
                if (selected) setState(() => _cropStyle = 'circle');
              },
            ),
          ],
        ),
      ],
    );
  }

  void _reset() {
    setState(() {
      _original = null;
      _cropped = null;
      _cropStyle = 'rectangle';
    });
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final hasCropped = _cropped != null;
    final hasOriginal = _original != null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('图片裁剪'),
        actions: [
          if (hasOriginal || hasCropped)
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
            _cropShapeSelector(),
            const SizedBox(height: MeiSpacing.md),
            if (!hasOriginal && !hasCropped) ...[
              SizedBox(
                height: 300,
                child: Center(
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
                ),
              ),
            ] else ...[
              Card(
                elevation: 0,
                color: MeiLight.bgElevated,
                shape: RoundedRectangleBorder(
                  borderRadius: MeiRadius.md,
                  side: BorderSide(color: MeiLight.borderDefault, width: 1),
                ),
                clipBehavior: Clip.antiAlias,
                child: Padding(
                  padding: const EdgeInsets.all(MeiSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        hasCropped ? '裁剪结果' : '已选择图片 (未裁剪)',
                        style: MeiTextStyle.sm.copyWith(fontWeight: MeiFontWeight.semibold, color: MeiLight.textPrimary),
                      ),
                      const SizedBox(height: MeiSpacing.sm),
                      ClipRRect(
                        borderRadius: MeiRadius.md,
                        child: Container(
                          color: Colors.black.withValues(alpha: 0.05),
                          height: 320,
                          width: double.infinity,
                          child: Image.file(
                            hasCropped ? _cropped! : _original!,
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: MeiSpacing.md),
              if (hasCropped) ...[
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
                        label: '分享裁剪图',
                        color: MeiBlue.v500,
                        onTap: _share,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: MeiSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: _actionBtn(
                        icon: Icons.crop,
                        label: '重新裁剪',
                        color: MeiLight.textSecondary,
                        onTap: () => _cropImage(_original!.path),
                      ),
                    ),
                    const SizedBox(width: MeiSpacing.sm),
                    Expanded(
                      child: _actionBtn(
                        icon: Icons.refresh,
                        label: '选择其他图片',
                        color: MeiLight.textSecondary,
                        onTap: _pickImage,
                      ),
                    ),
                  ],
                ),
              ] else ...[
                Row(
                  children: [
                    Expanded(
                      child: _actionBtn(
                        icon: Icons.crop,
                        label: '开始裁剪',
                        color: cs.primary,
                        onTap: () => _cropImage(_original!.path),
                      ),
                    ),
                    const SizedBox(width: MeiSpacing.sm),
                    Expanded(
                      child: _actionBtn(
                        icon: Icons.refresh,
                        label: '重新选择',
                        color: MeiBlue.v500,
                        onTap: _pickImage,
                      ),
                    ),
                  ],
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
