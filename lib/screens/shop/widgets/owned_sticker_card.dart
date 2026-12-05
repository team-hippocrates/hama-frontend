import 'package:flutter/material.dart';
import '../../../models/sticker.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../../../widgets/sticker_image.dart';

// 보관함 스티커 카드 (피그마 "마이페이지 - 스티커 보관함", 170x190)
// 그림 칸(+ ×N) + 이름 + "11.20 획득"
class OwnedStickerCard extends StatelessWidget {
  const OwnedStickerCard({
    super.key,
    required this.sticker,
    required this.imageBackground,
  });

  final OwnedSticker sticker;
  final Color imageBackground;

  @override
  Widget build(BuildContext context) {
    final date = sticker.lastPurchasedAt;
    final dateText =
        '${date.month.toString().padLeft(2, '0')}.'
        '${date.day.toString().padLeft(2, '0')} 획득';

    return Container(
      padding: const EdgeInsets.fromLTRB(11, 11, 11, 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 그림 칸 (112 높이)
          Container(
            height: 112,
            decoration: BoxDecoration(
              color: imageBackground,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Stack(
              children: [
                // 피그마: 그림은 100x92 안에 가운데로 맞춰요
                Center(
                  child: SizedBox(
                    width: 100,
                    height: 92,
                    child: StickerImage(
                      name: sticker.name,
                      imageUrl: sticker.imageUrl,
                    ),
                  ),
                ),
                // 몇 장 모았는지 (×2)
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '×${sticker.count}',
                      style: AppTextStyles.noto(
                        12,
                        FontWeight.w700,
                        color: AppColors.blueDeep,
                        lineHeight: 16,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14), // 피그마: 6 + 빈칸 2 + 6
          Text(
            sticker.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.noto(14, FontWeight.w700, lineHeight: 19),
          ),
          const SizedBox(height: 6),
          Text(
            dateText,
            style: AppTextStyles.noto(
              12,
              FontWeight.w500,
              color: AppColors.textSecondary,
              lineHeight: 16,
            ),
          ),
        ],
      ),
    );
  }
}
