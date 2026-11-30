import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';

class StreakCard extends StatelessWidget {
  const StreakCard({
    super.key,
    required this.streakDays,
    required this.captionPrefix,
    required this.captionHighlight,
  });

  final int streakDays; // 연속 출석 일수
  final String captionPrefix; // "내일 출석하면 7일 보너스 "
  final String captionHighlight; // "+5 코인" (파란 글자)

  @override
  Widget build(BuildContext context) {
    // 7칸 중 채울 칸 수 (7일이 지나면 다시 1칸부터)
    final filled = streakDays == 0 ? 0 : (streakDays - 1) % 7 + 1;

    return Container(
      height: 145,
      clipBehavior: Clip.hardEdge,
      decoration: BoxDecoration(
        color: AppColors.yellow,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Stack(
        children: [
          Positioned(
            top: 13,
            right: 20,
            child: Image.asset(
              'assets/images/hama_heart.png',
              width: 93,
              height: 119,
              fit: BoxFit.contain,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '연속 출석',
                  style: AppTextStyles.body.copyWith(color: AppColors.blueDeep),
                ),
                const SizedBox(height: 10),
                Text(
                  '$streakDays일째',
                  style: AppTextStyles.number.copyWith(fontSize: 34, height: 1),
                ),
                const SizedBox(height: 12),
                Row(
                  spacing: 4,
                  children: List.generate(7, (i) {
                    return Container(
                      width: 25,
                      height: 8,
                      decoration: BoxDecoration(
                        color: i < filled ? AppColors.blue : AppColors.surface,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 9),
                Text.rich(
                  TextSpan(
                    style: AppTextStyles.body.copyWith(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                    children: [
                      TextSpan(text: captionPrefix),
                      TextSpan(
                        text: captionHighlight,
                        style: const TextStyle(color: AppColors.blueDeep),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
