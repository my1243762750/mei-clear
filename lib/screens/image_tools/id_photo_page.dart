import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:gal/gal.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import 'package:mei_clear/services/clipimg_service.dart';
import 'package:mei_clear/theme/mei_colors.dart';
import 'package:mei_clear/theme/mei_radius.dart';
import 'package:mei_clear/theme/mei_spacing.dart';

const _clothesData = {
  '男装': [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16],
  '女装': [17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31, 32],
  '童装': [33, 34, 35, 36, 37, 38, 39, 40, 41, 42, 43, 44, 45, 46, 47, 48],
};

const _bgColors = [
  ('白色', 'white', Color(0xFFFFFFFF)),
  ('红色', 'red', Color(0xFFFF0000)),
  ('深红', 'dark_red', Color(0xFFCC0000)),
  ('蓝色', 'blue', Color(0xFF438EDB)),
  ('浅蓝', 'tint', Color(0xFF4DB8FF)),
  ('深蓝', 'dark_blue', Color(0xFF003399)),
  ('灰色', 'gray', Color(0xFF999999)),
  ('渐变蓝', '#3492C4,#ffffff', null),
  ('渐变灰', '#9c9c9c,#f9f9f9', null),
];

class IdPhotoPage extends StatefulWidget {
  const IdPhotoPage({super.key});

  @override
  State<IdPhotoPage> createState() => _IdPhotoPageState();
}

class _IdPhotoPageState extends State<IdPhotoPage>
    with SingleTickerProviderStateMixin {
  final _picker = ImagePicker();
  final _apiKeyController = TextEditingController();

  bool _showSettings = false;
  bool _showKey = false;

  File? _original;
  String _bgColor = 'white';
  String _filetype = 'jpg';

  bool _creating = false;
  String? _step1Error;
  String? _idphotoImgName;
  Uint8List? _idphotoPreview;
  String? _idphotoDownloadUrl;

  String _clothesGroup = '男装';
  int _clothesId = 1;
  bool _changing = false;
  String? _step2Error;
  String? _clothesDownloadUrl;
  Uint8List? _clothesPreview;

  bool _downloading = false;
  String _activeDisplay = 'original';

  String? _toastMsg;
  String _toastType = 'error';

  late final AnimationController _slideCtrl;
  late final Animation<double> _slideAnim;

  @override
  void initState() {
    super.initState();
    _slideCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    );
    _slideAnim = CurvedAnimation(parent: _slideCtrl, curve: Curves.easeOut);
  }

  @override
  void dispose() {
    _apiKeyController.dispose();
    _slideCtrl.dispose();
    super.dispose();
  }

  void _toast(String msg, {String type = 'error'}) {
    setState(() {
      _toastMsg = msg;
      _toastType = type;
    });
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) setState(() => _toastMsg = null);
    });
  }

  void _reset() {
    setState(() {
      _idphotoImgName = null;
      _idphotoPreview = null;
      _idphotoDownloadUrl = null;
      _clothesDownloadUrl = null;
      _clothesPreview = null;
      _step1Error = null;
      _step2Error = null;
      _activeDisplay = 'original';
    });
  }

  Uint8List? get _heroBytes {
    if (_activeDisplay == 'result' && _clothesPreview != null) return _clothesPreview;
    if (_activeDisplay == 'idphoto' && _idphotoPreview != null) return _idphotoPreview;
    return null;
  }

  String get _heroLabel {
    if (_activeDisplay == 'result') return '最终换装';
    if (_activeDisplay == 'idphoto') return '证件照成果';
    return '原始照片';
  }

  Future<void> _pickImage() async {
    final x = await _picker.pickImage(source: ImageSource.gallery);
    if (x == null) return;
    setState(() {
      _original = File(x.path);
      _reset();
    });
  }

  Future<void> _handleCreate() async {
    if (_apiKeyController.text.trim().isEmpty) { _toast('请先设置 API Key'); return; }
    if (_original == null) { _toast('请先选择照片'); return; }

    setState(() { _creating = true; _step1Error = null; _idphotoImgName = null; _idphotoPreview = null; _idphotoDownloadUrl = null; _clothesDownloadUrl = null; _clothesPreview = null; });

    try {
      final r = await ClipImgService.createIdPhoto(
        apiKey: _apiKeyController.text.trim(),
        imageFile: _original!,
        color: _bgColor,
        filetype: _filetype,
      );
      setState(() {
        _idphotoImgName = r.imgName;
        _idphotoDownloadUrl = r.downloadUrl;
        if (r.imageBase64 != null) {
          _idphotoPreview = base64Decode(r.imageBase64!.replaceAll(RegExp(r'\s'), ''));
          _activeDisplay = 'idphoto';
        }
      });
      _slideCtrl.forward();
    } catch (e) {
      setState(() => _step1Error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  Future<void> _handleChangeClothes() async {
    if (_idphotoImgName == null) return;

    setState(() { _changing = true; _step2Error = null; _clothesDownloadUrl = null; _clothesPreview = null; });

    try {
      final r = await ClipImgService.changeClothes(
        apiKey: _apiKeyController.text.trim(),
        imgName: _idphotoImgName!,
        clothesId: _clothesId,
        bgColor: _bgColor,
        filetype: _filetype,
      );
      setState(() {
        _clothesDownloadUrl = r.downloadUrl;
        if (r.imageBase64 != null) {
          _clothesPreview = base64Decode(r.imageBase64!.replaceAll(RegExp(r'\s'), ''));
          _activeDisplay = 'result';
        }
      });
    } catch (e) {
      setState(() => _step2Error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _changing = false);
    }
  }

  Future<void> _download() async {
    if (_apiKeyController.text.trim().isEmpty) return;
    final url = _activeDisplay == 'result' ? _clothesDownloadUrl : _idphotoDownloadUrl;
    if (url == null) return;

    setState(() => _downloading = true);
    try {
      final bytes = await ClipImgService.download(
        apiKey: _apiKeyController.text.trim(),
        downloadUrl: url,
      );
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/idphoto_${DateTime.now().millisecondsSinceEpoch}.jpg');
      await file.writeAsBytes(bytes);
      await Gal.putImage(file.path);
      _toast('已保存至相册', type: 'info');
    } catch (e) {
      _toast('下载失败: $e');
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  // ──────────────────────── Build ────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MeiLight.bgSurface,
      appBar: AppBar(
        backgroundColor: MeiLight.bgPage,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: const BackButton(color: MeiPrimary.v500),
        title: ShaderMask(
          shaderCallback: (bounds) => const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [MeiPrimary.v600, MeiPrimary.v400],
          ).createShader(bounds),
          child: const Text('可立图 AI 证件照', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
        ),
        centerTitle: true,
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(MeiSpacing.lg, MeiSpacing.lg, MeiSpacing.lg, 80),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _apiSettingsCard,
                const SizedBox(height: MeiSpacing.lg),
                _step1Card,
                if (_original != null) ...[
                  const SizedBox(height: MeiSpacing.lg),
                  _previewGallery,
                ],
                if (_idphotoImgName != null) ...[
                  const SizedBox(height: MeiSpacing.lg),
                  FadeTransition(opacity: _slideAnim, child: _step2Card),
                ],
              ],
            ),
          ),
          if (_toastMsg != null) _toastWidget,
        ],
      ),
    );
  }

  // ── API Settings ──

  Widget get _apiSettingsCard => Container(
    decoration: BoxDecoration(
      border: Border.all(color: _showSettings ? MeiPrimary.v200 : MeiLight.borderDefault),
      borderRadius: MeiRadius.xl,
      color: MeiLight.bgElevated,
    ),
    child: Column(
      children: [
        InkWell(
          borderRadius: MeiRadius.xl,
          onTap: () => setState(() => _showSettings = !_showSettings),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: MeiSpacing.md, vertical: MeiSpacing.sm),
            child: Row(
              children: [
                Icon(Icons.key, size: 16, color: MeiLight.textSecondary),
                const SizedBox(width: MeiSpacing.sm),
                Text('API Key 设置', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: MeiLight.textSecondary)),
                const Spacer(),
                Text(_showSettings ? '收起' : '展开', style: TextStyle(fontSize: 12, color: MeiLight.textTertiary)),
                Icon(_showSettings ? Icons.expand_less : Icons.expand_more, size: 18, color: MeiLight.textTertiary),
              ],
            ),
          ),
        ),
        if (_showSettings) ...[
          const Divider(height: 1, indent: MeiSpacing.md, endIndent: MeiSpacing.md),
          Padding(
            padding: const EdgeInsets.all(MeiSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('可立图 API Key', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: MeiPrimary.v500, letterSpacing: 0.5)),
                const SizedBox(height: MeiSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _apiKeyController,
                        obscureText: !_showKey,
                        style: const TextStyle(fontSize: 14, fontFamily: 'monospace'),
                        decoration: InputDecoration(
                          hintText: '粘贴你的 API Key',
                          isDense: true,
                          border: OutlineInputBorder(borderRadius: MeiRadius.lg),
                          contentPadding: const EdgeInsets.symmetric(horizontal: MeiSpacing.md, vertical: 12),
                          suffixIcon: IconButton(
                            icon: Icon(_showKey ? Icons.visibility_off : Icons.visibility, size: 18),
                            onPressed: () => setState(() => _showKey = !_showKey),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: MeiSpacing.sm),
                Row(
                  children: [
                    Icon(Icons.link, size: 12, color: MeiLight.textLink),
                    const SizedBox(width: 4),
                    GestureDetector(
                      onTap: () {},
                      child: Text('还没有 Key？官网免费获取 →', style: TextStyle(fontSize: 11, color: MeiLight.textLink, fontWeight: FontWeight.w600)),
                    ),
                  ],
                ),
                const SizedBox(height: MeiSpacing.sm),
                Row(
                  children: [
                    Icon(Icons.shield_outlined, size: 12, color: MeiSemantic.success),
                    const SizedBox(width: 4),
                    Text('Key 仅保存在本地，预览前两步免费。', style: TextStyle(fontSize: 11, color: MeiLight.textTertiary)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ],
    ),
  );

  // ── Step 1 ──

  Widget get _step1Card => Container(
    decoration: BoxDecoration(
      borderRadius: MeiRadius.xl,
      border: Border.all(color: MeiLight.borderDefault),
      color: MeiLight.bgElevated,
    ),
    child: Padding(
      padding: const EdgeInsets.all(MeiSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            _stepBadge('1', MeiPrimary.v500),
            const SizedBox(width: MeiSpacing.sm),
            Text('上传照片', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: MeiLight.textPrimary)),
          ]),
          const SizedBox(height: MeiSpacing.lg),

          // Upload area
          GestureDetector(
            onTap: _pickImage,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: double.infinity,
              padding: const EdgeInsets.all(MeiSpacing.lg),
              decoration: BoxDecoration(
                borderRadius: MeiRadius.lg,
                border: Border.all(
                  color: _original != null ? MeiPrimary.v200 : MeiLight.borderDefault,
                  width: 2,
                  strokeAlign: BorderSide.strokeAlignInside,
                ),
                color: _original != null ? MeiPrimary.v50 : MeiLight.bgSurface,
              ),
              child: Column(
                children: [
                  Text(_original != null ? '✅' : '📸', style: const TextStyle(fontSize: 28)),
                  const SizedBox(height: MeiSpacing.sm),
                  Text(_original != null ? '照片已就绪' : '点击上传原始照片', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: MeiLight.textPrimary)),
                  if (_original != null) ...[
                    const SizedBox(height: MeiSpacing.md),
                    Container(
                      height: 160,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.04),
                        borderRadius: MeiRadius.md,
                      ),
                      child: ClipRRect(
                        borderRadius: MeiRadius.md,
                        child: Image.file(_original!, fit: BoxFit.contain),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: MeiSpacing.lg),

          // BG color
          Text('背景色', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: MeiLight.textTertiary, letterSpacing: 0.5)),
          const SizedBox(height: MeiSpacing.sm),
          Wrap(
            spacing: MeiSpacing.sm, runSpacing: MeiSpacing.sm,
            children: _bgColors.map((c) {
              final sel = _bgColor == c.$2;
              final grad = c.$3 == null;
              return GestureDetector(
                onTap: () { setState(() { _bgColor = c.$2; _reset(); }); },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  width: 40, height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: grad ? _grad(c.$2) : null,
                    color: grad ? null : c.$3,
                    border: Border.all(color: sel ? MeiPrimary.v500 : MeiLight.borderDefault, width: sel ? 3 : 1),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: MeiSpacing.lg),

          // Format + generate
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                flex: 1,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('格式', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: MeiLight.textTertiary, letterSpacing: 0.5)),
                    const SizedBox(height: MeiSpacing.sm),
                    Container(
                      decoration: BoxDecoration(borderRadius: MeiRadius.lg, color: MeiLight.bgSurface),
                      child: Row(
                        children: ['jpg', 'png'].map((f) {
                          final active = _filetype == f;
                          return Expanded(
                            child: GestureDetector(
                              onTap: () { setState(() { _filetype = f; _reset(); }); },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 150),
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                decoration: BoxDecoration(
                                  borderRadius: MeiRadius.lg,
                                  color: active ? MeiPrimary.v500 : Colors.transparent,
                                ),
                                child: Text(f.toUpperCase(), textAlign: TextAlign.center, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: active ? Colors.white : MeiLight.textTertiary)),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: MeiSpacing.md),
              Expanded(
                flex: 2,
                child: SizedBox(
                  height: 46,
                  child: FilledButton.icon(
                    onPressed: (_creating || _original == null) ? null : _handleCreate,
                    icon: _creating
                        ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.auto_fix_high, size: 18),
                    label: Text(_creating ? '正在处理...' : '生成证件照'),
                    style: FilledButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: MeiRadius.lg)),
                  ),
                ),
              ),
            ],
          ),
          if (_step1Error != null) ...[const SizedBox(height: MeiSpacing.md), _errBanner(_step1Error!)],
        ],
      ),
    ),
  );

  // ── Preview Gallery ──

  Widget get _previewGallery => Container(
    decoration: BoxDecoration(
      borderRadius: MeiRadius.xxl,
      border: Border.all(color: MeiLight.borderDefault),
      color: MeiLight.bgElevated,
    ),
    child: Padding(
      padding: const EdgeInsets.all(MeiSpacing.lg),
      child: Column(
        children: [
          Text('预览区域', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: MeiLight.textTertiary, letterSpacing: 1)),
          const SizedBox(height: MeiSpacing.md),

          // Hero
          Container(
            width: double.infinity, height: 380,
            decoration: BoxDecoration(
              borderRadius: MeiRadius.xl,
              color: MeiLight.bgPage,
              border: Border.all(color: MeiLight.borderDefault),
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (_heroBytes != null)
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    child: Image.memory(key: ValueKey(_activeDisplay), _heroBytes!, fit: BoxFit.contain, width: double.infinity, height: double.infinity),
                  )
                else if (_original != null)
                  Image.file(_original!, fit: BoxFit.contain, width: double.infinity, height: double.infinity)
                else
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('✨', style: TextStyle(fontSize: 48)),
                      const SizedBox(height: MeiSpacing.sm),
                      Text('准备迎接你的完美证件照', style: TextStyle(fontSize: 14, color: MeiLight.textTertiary)),
                    ],
                  ),
                Positioned(
                  top: 8, right: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: Colors.black54, borderRadius: MeiRadius.full),
                    child: Text(_heroLabel, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w500)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: MeiSpacing.md),

          // Thumbnails
          SizedBox(
            height: 80,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (_original != null)
                  _thumb(FileImage(_original!), _activeDisplay == 'original', () => setState(() => _activeDisplay = 'original')),
                if (_original != null && _idphotoPreview != null) const SizedBox(width: MeiSpacing.sm),
                if (_idphotoPreview != null)
                  _thumb(MemoryImage(_idphotoPreview!), _activeDisplay == 'idphoto', () => setState(() => _activeDisplay = 'idphoto')),
                if (_idphotoPreview != null && _clothesPreview != null) const SizedBox(width: MeiSpacing.sm),
                if (_clothesPreview != null)
                  _thumb(MemoryImage(_clothesPreview!), _activeDisplay == 'result', () => setState(() => _activeDisplay = 'result')),
              ],
            ),
          ),

          if (_idphotoPreview != null) ...[
            const SizedBox(height: MeiSpacing.md),
            SizedBox(
              width: double.infinity, height: 50,
              child: FilledButton.icon(
                onPressed: _downloading ? null : _download,
                icon: _downloading
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.download, size: 20),
                label: Text(_activeDisplay == 'result' ? '下载最终换装图' : '下载证件照成果'),
                style: FilledButton.styleFrom(
                  shape: RoundedRectangleBorder(borderRadius: MeiRadius.xl),
                ),
              ),
            ),
          ],
        ],
      ),
    ),
  );

  Widget _thumb(ImageProvider img, bool active, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 64, height: 80,
        decoration: BoxDecoration(
          borderRadius: MeiRadius.lg,
          border: Border.all(color: active ? MeiPrimary.v500 : MeiLight.borderDefault, width: active ? 3 : 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: Image(image: img, fit: BoxFit.cover, width: double.infinity, height: double.infinity),
      ),
    );
  }

  // ── Step 2 ──

  Widget get _step2Card => Container(
    decoration: BoxDecoration(
      borderRadius: MeiRadius.xl,
      border: Border.all(color: MeiLight.borderDefault),
      color: MeiLight.bgElevated,
    ),
    child: Padding(
      padding: const EdgeInsets.all(MeiSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            _stepBadge('2', MeiSemantic.success),
            const SizedBox(width: MeiSpacing.sm),
            Text('选择正装', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: MeiLight.textPrimary)),
          ]),
          const SizedBox(height: MeiSpacing.lg),

          // Tabs
          Container(
            decoration: BoxDecoration(borderRadius: MeiRadius.lg, color: MeiLight.bgSurface),
            child: Row(
              children: _clothesData.keys.map((g) {
                final active = _clothesGroup == g;
                final cnt = _clothesData[g]!.length;
                return Expanded(
                  child: GestureDetector(
                    onTap: () { setState(() { _clothesGroup = g; _clothesId = _clothesData[g]!.first; }); },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        borderRadius: MeiRadius.lg,
                        color: active ? MeiPrimary.v500 : Colors.transparent,
                        boxShadow: active ? [
                          BoxShadow(
                            color: MeiPrimary.v500.withValues(alpha: 0.2),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          )
                        ] : null,
                      ),
                      child: Text('$g ($cnt)', textAlign: TextAlign.center, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: active ? Colors.white : MeiLight.textTertiary)),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: MeiSpacing.md),

          _clothesGrid,
          const SizedBox(height: MeiSpacing.md),

          if (_step2Error != null) ...[_errBanner(_step2Error!), const SizedBox(height: MeiSpacing.md)],

          SizedBox(
            width: double.infinity, height: 48,
            child: FilledButton.icon(
              onPressed: _changing ? null : _handleChangeClothes,
              icon: _changing
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.checkroom, size: 18),
              label: Text(_changing ? '换装中...' : '一键换装'),
              style: FilledButton.styleFrom(
                backgroundColor: MeiSemantic.success,
                shape: RoundedRectangleBorder(borderRadius: MeiRadius.lg),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget get _clothesGrid {
    final items = _clothesData[_clothesGroup]!;
    final w = MediaQuery.of(context).size.width - 2 * MeiSpacing.lg - 2 * MeiSpacing.lg;
    final cols = (w / 80).floor().clamp(3, 6);
    return SizedBox(
      height: 280,
      child: GridView.builder(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: cols, mainAxisSpacing: 8, crossAxisSpacing: 8, childAspectRatio: 0.72,
        ),
        itemCount: items.length,
        itemBuilder: (_, i) {
          final id = items[i];
          final sel = _clothesId == id;
          return GestureDetector(
            onTap: () => setState(() => _clothesId = id),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              decoration: BoxDecoration(
                borderRadius: MeiRadius.lg,
                border: Border.all(color: sel ? MeiPrimary.v500 : MeiLight.borderDefault, width: sel ? 2 : 1),
                color: sel ? MeiPrimary.v50 : null,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: ClipRRect(
                        borderRadius: MeiRadius.sm,
                        child: Image.asset(
                          'assets/clothes/$_clothesGroup/$id.${(id >= 74 && id <= 76) ? "png" : "jpg"}',
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => const Icon(Icons.checkroom, size: 28),
                        ),
                      ),
                    ),
                  ),
                  Text('$id', style: TextStyle(fontSize: 10, color: sel ? MeiPrimary.v500 : MeiLight.textTertiary, fontWeight: sel ? FontWeight.w600 : FontWeight.normal)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ── Shared ──

  Widget _stepBadge(String n, Color c) => Container(
    width: 28, height: 28,
    decoration: BoxDecoration(color: c, shape: BoxShape.circle),
    child: Center(child: Text(n, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold))),
  );

  Widget _errBanner(String msg) => Container(
    padding: const EdgeInsets.symmetric(horizontal: MeiSpacing.md, vertical: MeiSpacing.sm),
    decoration: BoxDecoration(
      color: MeiSemantic.errorLight,
      borderRadius: MeiRadius.md,
      border: Border.all(color: MeiSemantic.errorLight),
    ),
    child: Row(
      children: [
        const Icon(Icons.error_outline, size: 16, color: Color(0xFFB91C1C)),
        const SizedBox(width: MeiSpacing.sm),
        Expanded(child: Text(msg, style: const TextStyle(fontSize: 13, color: Color(0xFFB91C1C)))),
      ],
    ),
  );

  LinearGradient? _grad(String v) {
    if (v == '#3492C4,#ffffff') return const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF3492C4), Color(0xFFFFFFFF)]);
    if (v == '#9c9c9c,#f9f9f9') return const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF9C9C9C), Color(0xFFF9F9F9)]);
    return null;
  }

  Widget get _toastWidget => Positioned(
    bottom: 40, left: MeiSpacing.lg, right: MeiSpacing.lg,
    child: Material(
      elevation: 6,
      borderRadius: MeiRadius.md,
      color: _toastType == 'error' ? MeiLight.textPrimary : MeiPrimary.v500,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: MeiSpacing.lg, vertical: MeiSpacing.md),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_toastType == 'error' ? '⚠️' : 'ℹ️', style: const TextStyle(fontSize: 16)),
            const SizedBox(width: MeiSpacing.sm),
            Expanded(child: Text(_toastMsg ?? '', style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500))),
          ],
        ),
      ),
    ),
  );
}
