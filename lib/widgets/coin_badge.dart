import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

class CoinBadge extends StatelessWidget {
  const CoinBadge({
    super.key,
    required this.coin,
    this.height = 35,
    this.padding = const EdgeInsets.only(left: 8, right: 12),
    this.textStyle = AppTextStyles.coin,
  });

  final int? coin; // null 이면 아직 불러오는 중이라 '-' 로 보여줘요
  // 화면마다 크기가 조금 달라요 (홈 35, 샵 39)
  final double height;
  final EdgeInsets padding;
  final TextStyle textStyle;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.yellow,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 20,
            height: 20,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.coin,
              shape: BoxShape.circle,
            ),
            child: const Text(
              'C',
              style: TextStyle(
                fontFamily: 'Pretendard',
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.coinText,
                height: 1,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Text(coin?.toString() ?? '-', style: textStyle),
        ],
      ),
    );
  }
}
