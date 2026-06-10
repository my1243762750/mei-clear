import 'package:flutter/material.dart';
import 'package:clear_video/theme/mei_colors.dart';
import 'package:clear_video/theme/mei_spacing.dart';
import 'package:clear_video/theme/mei_radius.dart';
import 'package:clear_video/theme/mei_typography.dart';
import 'compress_page.dart';
import 'crop_page.dart';
import 'id_photo_page.dart';

class ImageToolScreen extends StatelessWidget {
  const ImageToolScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(MeiSpacing.xl, 0, MeiSpacing.xl, MeiSpacing.unit8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: MeiSpacing.xl),
              Text('图片工具箱', style: MeiTextStyle.h2.copyWith(color: MeiLight.textPrimary)),
              const SizedBox(height: MeiSpacing.xs),
              Text('压缩、裁剪、证件照，一站搞定', style: MeiTextStyle.base.copyWith(color: MeiLight.textSecondary)),
              const SizedBox(height: MeiSpacing.xl),
              _toolCard(
                context,
                icon: Icons.compress,
                title: '图片压缩',
                subtitle: '调整质量与尺寸，减小文件体积',
                color: MeiPrimary.v500,
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CompressPage())),
              ),
              const SizedBox(height: MeiSpacing.md),
              _toolCard(
                context,
                icon: Icons.crop,
                title: '图片裁剪',
                subtitle: '自由裁剪或按比例裁切',
                color: MeiBlue.v500,
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CropPage())),
              ),
              const SizedBox(height: MeiSpacing.md),
              _toolCard(
                context,
                icon: Icons.person,
                title: '证件照',
                subtitle: '标准尺寸 + 换底色，一键生成',
                color: MeiPurple.v500,
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const IdPhotoPage())),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _toolCard(BuildContext context, {required IconData icon, required String title, required String subtitle, required Color color, VoidCallback? onTap}) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: MeiRadius.lg,
        child: Padding(
          padding: const EdgeInsets.all(MeiSpacing.lg),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: MeiRadius.md),
                child: Icon(icon, color: color, size: 24),
              ),
              const SizedBox(width: MeiSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: MeiTextStyle.base.copyWith(fontWeight: MeiFontWeight.semibold, color: MeiLight.textPrimary)),
                    const SizedBox(height: MeiSpacing.xs),
                    Text(subtitle, style: MeiTextStyle.sm.copyWith(color: MeiLight.textSecondary)),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: MeiLight.textTertiary, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}
