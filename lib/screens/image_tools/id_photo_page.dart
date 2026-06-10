import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:gal/gal.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import 'package:clear_video/services/dianzizhao_service.dart';
import 'package:clear_video/theme/mei_colors.dart';
import 'package:clear_video/theme/mei_radius.dart';
import 'package:clear_video/theme/mei_spacing.dart';
import 'package:clear_video/theme/mei_typography.dart';

const _clothesData = {
  '男装': [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 101, 102, 103, 104, 105, 106, 107, 108, 109, 110, 111, 112, 113, 114, 115, 116, 117, 118, 119, 120, 121, 122, 123],
  '女装': [16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31, 32, 50, 51, 52, 53, 54, 55, 56, 57, 58, 59, 60, 61, 62, 63, 64, 65, 66, 67, 68, 69, 70, 71, 72, 73, 74, 75, 76, 77, 78, 79, 80, 81, 82, 83],
  '童装': [33, 34, 35, 36, 37, 38, 39, 40, 41, 42, 43, 44, 45, 46, 47, 48, 201, 202, 203, 204, 205, 206, 207, 208, 209, 210],
};

const _bgColors = [
  ('白色', 'white', Color(0xFFFFFFFF)),
  ('红色', 'red', Color(0xFFFF0000)),
  ('深红', 'dark_red', Color(0xFF990000)),
  ('蓝色', 'blue', Color(0xFF0066FF)),
  ('浅蓝', 'tint', Color(0xFF4DB8FF)),
  ('深蓝', 'dark_blue', Color(0xFF003399)),
  ('灰色', 'gray', Color(0xFF999999)),
  ('渐变蓝', '#3492C4,#ffffff', null),
  ('渐变灰', '#9c9c9c,#f9f9f9', null),
];

const _sizeOptions = {
  '1inch': {'label': '1寸', 'w': 295, 'h': 413, 'desc': '295×413px / 25×35mm'},
  '2inch': {'label': '2寸', 'w': 413, 'h': 579, 'desc': '413×579px / 35×49mm'},
};

class IdPhotoPage extends StatefulWidget {
  const IdPhotoPage({super.key});

  @override
  State<IdPhotoPage> createState() => _IdPhotoPageState();
}

class _IdPhotoPageState extends State<IdPhotoPage> {
  final _picker = ImagePicker();

  // API
  final _apiKeyController = TextEditingController();

  // State
  File? _original;
  String _bgColor = 'white';
  String _filetype = 'jpg';
  String _sizeKey = '1inch';

  // Step 1
  bool _creating = false;
  String? _step1Error;
  String? _idphotoPhotoid;
  Uint8List? _idphotoPreview;

  // Step 2 (clothes)
  String _clothesGroup = '男装';
  int _clothesId = 1;
  bool _changing = false;
  String? _step2Error;
  String? _clothesPhotoid;
  Uint8List? _clothesPreview;

  // Download
  bool _downloading = false;

  @override
  void initState() {
    super.initState();
    _apiKeyController.text = '1201d4bee89cf0b1b223b858a54fbdf4';
  }

  @override
  void dispose() {
    _apiKeyController.dispose();
    super.dispose();
  }

  int get _width => _sizeOptions[_sizeKey]!['w'] as int;
  int get _height => _sizeOptions[_sizeKey]!['h'] as int;

  Future<void> _pickImage() async {
    final x = await _picker.pickImage(source: ImageSource.gallery);
    if (x == null) return;
    setState(() {
      _original = File(x.path);
      _idphotoPhotoid = null;
      _idphotoPreview = null;
      _clothesPhotoid = null;
      _clothesPreview = null;
      _step1Error = null;
      _step2Error = null;
    });
  }

  Future<void> _handleCreate() async {
    if (_apiKeyController.text.trim().isEmpty) {
      setState(() => _step1Error = '请输入 API Key');
      return;
    }
    if (_original == null) {
      setState(() => _step1Error = '请先选择照片');
      return;
    }

    setState(() {
      _creating = true;
      _step1Error = null;
      _idphotoPhotoid = null;
      _idphotoPreview = null;
      _clothesPhotoid = null;
      _clothesPreview = null;
    });

    try {
      final result = await DianZiZhaoService.createIdPhoto(
        apiKey: _apiKeyController.text.trim(),
        imageFile: _original!,
        width: _width,
        height: _height,
        color: _bgColor,
        filetype: _filetype,
      );
      setState(() {
        _idphotoPhotoid = result.photoid;
        if (result.imageBase64 != null) {
          _idphotoPreview = _base64DecodeImage(result.imageBase64!);
        }
      });
    } catch (e) {
      setState(() => _step1Error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  Future<void> _handleChangeClothes() async {
    if (_idphotoPhotoid == null) return;

    setState(() {
      _changing = true;
      _step2Error = null;
      _clothesPhotoid = null;
      _clothesPreview = null;
    });

    try {
      final result = await DianZiZhaoService.changeClothes(
        apiKey: _apiKeyController.text.trim(),
        photoid: _idphotoPhotoid!,
        clothesId: _clothesId,
        width: _width,
        height: _height,
        color: _bgColor,
        filetype: _filetype,
      );
      setState(() {
        _clothesPhotoid = result.photoid;
        if (result.imageBase64 != null) {
          _clothesPreview = _base64DecodeImage(result.imageBase64!);
        }
      });
    } catch (e) {
      setState(() => _step2Error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _changing = false);
    }
  }

  Future<void> _download(String photoid, String type) async {
    if (_apiKeyController.text.trim().isEmpty) return;
    setState(() => _downloading = true);

    try {
      final bytes = await DianZiZhaoService.download(
        apiKey: _apiKeyController.text.trim(),
        photoid: photoid,
        type: type,
      );

      final dir = await getTemporaryDirectory();
      final path = '${dir.path}/idphoto_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final file = File(path);
      await file.writeAsBytes(bytes);

      await Gal.putImage(file.path);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('已保存至相册')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('下载失败: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  static Uint8List _base64DecodeImage(String base64) {
    return base64Decode(base64.replaceAll(RegExp(r'\s'), ''));
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('证件照')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(MeiSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _sectionTitle('API Key'),
            const SizedBox(height: MeiSpacing.sm),
            TextField(
              controller: _apiKeyController,
              obscureText: true,
              decoration: const InputDecoration(
                hintText: '输入电子照助手 API Key',
                isDense: true,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: MeiSpacing.lg),

            if (_original == null) ...[
              SizedBox(
                height: 160,
                child: Center(
                  child: FilledButton.icon(
                    onPressed: _pickImage,
                    icon: const Icon(Icons.add_photo_alternate_outlined),
                    label: const Text('选择照片'),
                  ),
                ),
              ),
            ] else ...[
              _sectionTitle('选择照片'),
              const SizedBox(height: MeiSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: MeiRadius.md,
                      child: Image.file(
                        _original!,
                        height: 180,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  const SizedBox(width: MeiSpacing.sm),
                  TextButton.icon(
                    onPressed: _pickImage,
                    icon: const Icon(Icons.swap_horiz, size: 16),
                    label: const Text('更换'),
                  ),
                ],
              ),
              const SizedBox(height: MeiSpacing.lg),

              _sectionTitle('尺寸'),
              const SizedBox(height: MeiSpacing.sm),
              _sizeChoices(),
              const SizedBox(height: MeiSpacing.md),

              _sectionTitle('背景色'),
              const SizedBox(height: MeiSpacing.sm),
              _colorChoices(),
              const SizedBox(height: MeiSpacing.md),

              _sectionTitle('输出格式'),
              const SizedBox(height: MeiSpacing.sm),
              _formatChoices(),
              const SizedBox(height: MeiSpacing.lg),

              if (_step1Error != null) _errorBanner(_step1Error!),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _creating ? null : _handleCreate,
                  icon: _creating
                      ? const SizedBox(
                          width: 16, height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.auto_fix_high),
                  label: Text(_creating ? '正在制作...' : '步骤 1：制作证件照'),
                ),
              ),
              const SizedBox(height: MeiSpacing.md),

              if (_idphotoPreview != null) ...[
                _resultCard(
                  title: '证件照预览',
                  bytes: _idphotoPreview!,
                  subtitle: 'photoid: ${_idphotoPhotoid?.substring(0, 20)}...',
                  actions: [
                    TextButton.icon(
                      onPressed: _downloading ? null : () => _download(_idphotoPhotoid!, 'idphoto'),
                      icon: _downloading
                          ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.download, size: 16),
                      label: const Text('下载无水印 (扣20点)'),
                    ),
                  ],
                ),
                const SizedBox(height: MeiSpacing.lg),
              ],

              if (_idphotoPhotoid != null) ...[
                _sectionTitle('换装'),
                const SizedBox(height: MeiSpacing.sm),
                _clothesTabs(),
                const SizedBox(height: MeiSpacing.sm),
                _clothesGrid(),
                const SizedBox(height: MeiSpacing.md),

                if (_step2Error != null) _errorBanner(_step2Error!),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _changing ? null : _handleChangeClothes,
                    style: FilledButton.styleFrom(backgroundColor: cs.secondary),
                    icon: _changing
                        ? const SizedBox(
                            width: 16, height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.checkroom),
                    label: Text(_changing ? '正在换装...' : '步骤 2：换装'),
                  ),
                ),
                const SizedBox(height: MeiSpacing.md),

                if (_clothesPreview != null) ...[
                  _resultCard(
                    title: '换装结果预览',
                    bytes: _clothesPreview!,
                    subtitle: 'photoid: ${_clothesPhotoid?.substring(0, 20)}...',
                    actions: [
                      TextButton.icon(
                        onPressed: _downloading ? null : () => _download(_clothesPhotoid!, 'clothes'),
                        icon: _downloading
                            ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                            : const Icon(Icons.download, size: 16),
                        label: const Text('下载无水印 (扣20点)'),
                      ),
                    ],
                  ),
                ],
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String text) {
    return Text(
      text,
      style: MeiTextStyle.sm.copyWith(
        fontWeight: MeiFontWeight.semibold,
        color: MeiLight.textSecondary,
      ),
    );
  }

  Widget _errorBanner(String message) {
    return Container(
      margin: const EdgeInsets.only(bottom: MeiSpacing.md),
      padding: const EdgeInsets.symmetric(horizontal: MeiSpacing.md, vertical: MeiSpacing.sm),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF0F0),
        borderRadius: MeiRadius.md,
        border: Border.all(color: const Color(0xFFFFCCCC)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, size: 16, color: Color(0xFFB91C1C)),
          const SizedBox(width: MeiSpacing.sm),
          Expanded(
            child: Text(message, style: const TextStyle(fontSize: 13, color: Color(0xFFB91C1C))),
          ),
        ],
      ),
    );
  }

  Widget _sizeChoices() {
    return Wrap(
      spacing: MeiSpacing.sm,
      runSpacing: MeiSpacing.sm,
      children: _sizeOptions.entries.map((e) {
        final selected = _sizeKey == e.key;
        final v = e.value;
        return ChoiceChip(
          label: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(v['label'] as String),
              Text(v['desc'] as String, style: const TextStyle(fontSize: 10)),
            ],
          ),
          selected: selected,
          onSelected: (_) {
            setState(() {
              _sizeKey = e.key;
              _idphotoPhotoid = null;
              _idphotoPreview = null;
              _clothesPhotoid = null;
              _clothesPreview = null;
            });
          },
        );
      }).toList(),
    );
  }

  Widget _colorChoices() {
    return Wrap(
      spacing: MeiSpacing.sm,
      runSpacing: MeiSpacing.sm,
      children: _bgColors.map((c) {
        final selected = _bgColor == c.$2;
        final isGradient = c.$3 == null;
        return Tooltip(
          message: c.$1,
          child: InkWell(
            borderRadius: MeiRadius.full,
            onTap: () {
              setState(() {
                _bgColor = c.$2;
                _idphotoPhotoid = null;
                _idphotoPreview = null;
                _clothesPhotoid = null;
                _clothesPreview = null;
              });
            },
            child: Container(
              width: 36, height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: isGradient ? _gradientFor(c.$2) : null,
                color: isGradient ? null : c.$3,
                border: Border.all(
                  color: selected ? Theme.of(context).colorScheme.primary : const Color(0xFFE5E7EB),
                  width: selected ? 3 : 1,
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  LinearGradient? _gradientFor(String value) {
    if (value == '#3492C4,#ffffff') {
      return const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF3492C4), Color(0xFFFFFFFF)],
      );
    }
    if (value == '#9c9c9c,#f9f9f9') {
      return const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF9C9C9C), Color(0xFFF9F9F9)],
      );
    }
    return null;
  }

  Widget _formatChoices() {
    return SegmentedButton<String>(
      segments: const [
        ButtonSegment(value: 'jpg', label: Text('JPG')),
        ButtonSegment(value: 'png', label: Text('PNG')),
      ],
      selected: {_filetype},
      onSelectionChanged: (v) {
        setState(() {
          _filetype = v.first;
          _idphotoPhotoid = null;
          _idphotoPreview = null;
          _clothesPhotoid = null;
          _clothesPreview = null;
        });
      },
    );
  }

  Widget _clothesTabs() {
    return Row(
      children: _clothesData.keys.map((group) {
        final active = _clothesGroup == group;
        final count = _clothesData[group]!.length;
        return Padding(
          padding: const EdgeInsets.only(right: MeiSpacing.sm),
          child: ChoiceChip(
            label: Text('$group ($count)'),
            selected: active,
            onSelected: (_) {
              setState(() {
                _clothesGroup = group;
                _clothesId = _clothesData[group]!.first;
              });
            },
          ),
        );
      }).toList(),
    );
  }

  Widget _clothesGrid() {
    final items = _clothesData[_clothesGroup]!;
    return SizedBox(
      height: 200,
      child: GridView.builder(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 5,
          mainAxisSpacing: 6,
          crossAxisSpacing: 6,
          childAspectRatio: 0.75,
        ),
        itemCount: items.length,
        itemBuilder: (context, index) {
          final id = items[index];
          final selected = _clothesId == id;
          return InkWell(
            borderRadius: MeiRadius.md,
            onTap: () => setState(() => _clothesId = id),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: MeiRadius.md,
                border: Border.all(
                  color: selected
                      ? Theme.of(context).colorScheme.primary
                      : const Color(0xFFE5E7EB),
                  width: selected ? 2 : 1,
                ),
                color: selected
                    ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.08)
                    : null,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(2),
                      child: ClipRRect(
                        borderRadius: MeiRadius.sm,
                        child: Image.asset(
                          'assets/clothes/$_clothesGroup/$id.jpg',
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => Image.asset(
                            'assets/clothes/$_clothesGroup/$id.png',
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) =>
                                const Icon(Icons.checkroom, size: 28),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Text(
                    '$id',
                    style: const TextStyle(fontSize: 10, color: Color(0xFF6B7280)),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _resultCard({
    required String title,
    required Uint8List bytes,
    required String subtitle,
    required List<Widget> actions,
  }) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: MeiRadius.md,
        border: Border.all(color: const Color(0xFFD0D5DD)),
      ),
      padding: const EdgeInsets.all(MeiSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: MeiTextStyle.sm.copyWith(fontWeight: MeiFontWeight.semibold),
          ),
          const SizedBox(height: MeiSpacing.sm),
          Center(
            child: ClipRRect(
              borderRadius: MeiRadius.md,
              child: Image.memory(
                bytes,
                height: 300,
                fit: BoxFit.contain,
              ),
            ),
          ),
          const SizedBox(height: MeiSpacing.sm),
          Text(
            subtitle,
            style: const TextStyle(fontSize: 11, color: Color(0xFF6B7280), fontFamily: 'monospace'),
          ),
          const SizedBox(height: MeiSpacing.sm),
          Row(
            children: actions,
          ),
        ],
      ),
    );
  }
}
