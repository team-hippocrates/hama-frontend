import 'package:flutter/material.dart';
import '../../../models/sticker.dart';
import '../../../theme/app_colors.dart';

// 스티커 카드 (피그마 "똑똑 SHOP - 스티커", 170x208)
// 위 그림 칸 + 이름 + "30코인 구매" 버튼
class StickerCard extends StatelessWidget {
  const StickerCard({
    super.key,
    required this.sticker,
    required this.imageBackground,
    required this.onBuy,
  });

  final Sticker sticker;
  final Color imageBackground; // 노랑/하늘 번갈아 (피그마처럼 체크무늬)
  final VoidCallback? onBuy;

  static const _buttonText = TextStyle(
    fontFamily: 'Pretendard',
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: AppColors.textOnButton,
  );

  @override
  Widget build(BuildContext context) {
    final owned = sticker.isOwned;

    return Container(
      height: 208,
      padding: const EdgeInsets.all(9), // 테두리 1 + 안쪽 9 = 피그마 10
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 그림 칸 (110 높이)
          Container(
            height: 110,
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: imageBackground,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Image.network(
              sticker.imageUrl,
              fit: BoxFit.contain,
              // 웹: 그림 서버가 CORS를 막아도 <img> 태그로 대신 보여줘요
              webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
              errorBuilder: (_, _, _) => const Icon(
                Icons.image_not_supported_outlined,
                color: AppColors.textHint,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.only(left: 2),
            child: Text(
              sticker.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: 'Pretendard',
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          const Spacer(),
          // 구매 버튼 (40 높이)
          GestureDetector(
            onTap: owned ? null : onBuy,
            child: Container(
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: owned ? AppColors.blueDisabled : AppColors.blue,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                owned ? '보유 중' : '${sticker.price}코인 구매',
                style: owned
                    ? _buttonText.copyWith(color: AppColors.textSecondary)
                    : _buttonText,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
