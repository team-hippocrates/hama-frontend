import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';

class RewardCard extends StatelessWidget {
  const RewardCard({
    super.key,
    required this.label,
    required this.reward,
    this.highlighted = false,
  });

  final String label; // "7일 연속"
  final String reward; // "+5"
  final bool highlighted; // 다음 보너스면 하늘색으로 강조

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 73,
      decoration: BoxDecoration(
        color: highlighted ? AppColors.blueLight : AppColors.surface,
        border: highlighted ? null : Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            style: AppTextStyles.caption.copyWith(
              color: highlighted ? AppColors.blueDeep : AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            reward,
            style: AppTextStyles.number.copyWith(
              fontSize: 22,
              color: AppColors.blueDeep,
            ),
          ),
        ],
      ),
    );
  }
}
