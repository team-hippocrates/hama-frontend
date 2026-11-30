import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';

class MyPageStatCard extends StatelessWidget {
  const MyPageStatCard({
    super.key,
    required this.label,
    required this.value,
    required this.caption,
    this.captionColor = AppColors.blueDeep,
    this.highlighted = false,
    this.onTap,
  });

  final String label;
  final String value;
  final String caption;
  final Color captionColor;
  final bool highlighted;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: highlighted ? AppColors.yellow : AppColors.surface,
          border: highlighted ? null : Border.all(color: AppColors.border),
          borderRadius: BorderRadius.circular(22),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: AppTextStyles.noto(
                12,
                FontWeight.w700,
                color: AppColors.textSecondary,
                lineHeight: 16,
              ),
            ),
            const SizedBox(height: 4),
            Text(value, style: AppTextStyles.jua(24, lineHeight: 28)),
            const SizedBox(height: 4),
            Text(
              caption,
              style: AppTextStyles.noto(
                11,
                FontWeight.w700,
                color: captionColor,
                lineHeight: 15,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
