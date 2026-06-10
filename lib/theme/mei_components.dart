import 'package:flutter/material.dart';
import 'mei_colors.dart';
import 'mei_spacing.dart';
import 'mei_radius.dart';
import 'mei_typography.dart';

/// Mei UI System 增强组件库
/// 目的：通过封装底层组件，强制约束 AI 实现中的布局决策
class MeiButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool isPrimary;
  final bool isLoading;
  final Color? color;

  const MeiButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.isPrimary = true,
    this.isLoading = false,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    // 默认行为：全宽展示，高度固定
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: isPrimary
          ? ElevatedButton(
              onPressed: isLoading ? null : onPressed,
              style: ElevatedButton.styleFrom(
                backgroundColor: color ?? MeiPrimary.v500,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: MeiRadius.lg),
              ),
              child: _buildContent(),
            )
          : Material(
              color: (color ?? cs.primary).withValues(alpha: 0.08),
              borderRadius: MeiRadius.lg,
              child: InkWell(
                onTap: isLoading ? null : onPressed,
                borderRadius: MeiRadius.lg,
                child: Center(child: _buildContent()),
              ),
            ),
    );
  }

  Widget _buildContent() {
    if (isLoading) {
      return const SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
      );
    }
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 20),
          const SizedBox(width: MeiSpacing.sm),
        ],
        Text(
          label,
          style: MeiTextStyle.base.copyWith(
            fontWeight: MeiFontWeight.semibold,
            color: isPrimary ? Colors.white : (color ?? MeiPrimary.v500),
          ),
        ),
      ],
    );
  }
}

class MeiBadge extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final Color bgColor;

  const MeiBadge({
    super.key,
    required this.label,
    required this.icon,
    required this.color,
    required this.bgColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: MeiSpacing.sm, vertical: MeiSpacing.xs),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: MeiRadius.md,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: MeiSpacing.xs),
          Text(
            label,
            style: MeiTextStyle.xs.copyWith(
              fontWeight: MeiFontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class MeiLinkBox extends StatelessWidget {
  final String url;
  final VoidCallback onCopy;

  const MeiLinkBox({super.key, required this.url, required this.onCopy});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(MeiSpacing.md),
      decoration: BoxDecoration(
        color: MeiNeutral.v50,
        borderRadius: MeiRadius.md,
        border: Border.all(color: MeiNeutral.v200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            url,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: MeiTextStyle.sm.copyWith(color: MeiNeutral.v600, height: 1.4),
          ),
        ],
      ),
    );
  }
}
