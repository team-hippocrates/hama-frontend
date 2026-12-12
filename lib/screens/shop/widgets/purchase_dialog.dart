import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../../../widgets/sticker_image.dart';

// 구매 확인 팝업 (피그마 "똑똑 SHOP - 구매 확인 팝업", 310 너비)
// "구매하기"를 누르면 true, 닫기·취소면 false/null 을 돌려줘요
Future<bool?> showPurchaseDialog(
  BuildContext context, {
  required String category, // 이름 옆 작은 태그 ("스티커", "안경")
  required String name,
  required String imageUrl,
  required int coin, // 보유 코인
  required int price,
  required String notice, // 버튼 위 안내 두 줄
  Widget? image, // 노란 네모 안 그림 (없으면 스티커 그림)
}) {
  return showDialog<bool>(
    context: context,
    barrierColor: const Color(0x66141F33),
    builder: (context) => _PurchaseDialog(
      category: category,
      name: name,
      imageUrl: imageUrl,
      coin: coin,
      price: price,
      notice: notice,
      image: image,
    ),
  );
}

class _PurchaseDialog extends StatelessWidget {
  const _PurchaseDialog({
    required this.category,
    required this.name,
    required this.imageUrl,
    required this.coin,
    required this.price,
    required this.notice,
    this.image,
  });

  final String category;
  final String name;
  final String imageUrl;
  final int coin;
  final int price;
  final String notice;
  final Widget? image;

  @override
  Widget build(BuildContext context) {
    final left = coin - price;
    final enough = left >= 0;

    return Dialog(
      backgroundColor: AppColors.surface,
      insetPadding: const EdgeInsets.symmetric(horizontal: 40),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: SizedBox(
        width: 310,
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '이 아이템을 구매할까요?',
                    style: AppTextStyles.jua(21, lineHeight: 28),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    width: 132,
                    height: 100,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.yellow,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Center(
                      child:
                          image ?? StickerImage(name: name, imageUrl: imageUrl),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 6,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.blueLight,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          category,
                          style: AppTextStyles.noto(
                            11,
                            FontWeight.w700,
                            color: AppColors.blueDeep,
                            lineHeight: 16,
                          ),
                        ),
                      ),
                      Flexible(
                        child: Text(
                          name,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.noto(
                            18,
                            FontWeight.w700,
                            lineHeight: 25,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // 코인 계산
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      spacing: 8,
                      children: [
                        _row('보유 코인', '$coin'),
                        _row('사용 코인', '-$price', valueColor: AppColors.danger),
                        // 코인이 모자라면 남는 코인(마이너스)은 안 보여주고 아래 안내 + 막힌 버튼만
                        if (enough) ...[
                          Container(height: 1, color: AppColors.border),
                          _row(
                            '구매 후 남는 코인',
                            '$left',
                            bold: true,
                            valueColor: AppColors.blueDeep,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    enough ? notice : '코인이 ${-left}개 부족해요.\n퀴즈를 풀고 코인을 모아 보세요.',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.noto(
                      12,
                      FontWeight.w500,
                      color: enough
                          ? AppColors.textSecondary
                          : AppColors.danger,
                      lineHeight: 17,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    spacing: 8,
                    children: [
                      Expanded(
                        child: _button(
                          '취소',
                          background: AppColors.surface,
                          border: AppColors.inputBorder,
                          color: AppColors.textPrimary,
                          onTap: () => Navigator.of(context).pop(false),
                        ),
                      ),
                      Expanded(
                        child: _button(
                          '구매하기',
                          background: enough
                              ? AppColors.blue
                              : AppColors.blueDisabled,
                          color: enough
                              ? AppColors.textOnButton
                              : AppColors.textSecondary,
                          onTap: enough
                              ? () => Navigator.of(context).pop(true)
                              : null,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // 닫기 (오른쪽 위)
            Positioned(
              top: 18,
              right: 20,
              child: GestureDetector(
                onTap: () => Navigator.of(context).pop(false),
                child: SvgPicture.asset(
                  'assets/icons/ic_close_popup.svg',
                  width: 24,
                  height: 24,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(
    String label,
    String value, {
    bool bold = false,
    Color valueColor = AppColors.textPrimary,
  }) {
    return Row(
      children: [
        Text(
          label,
          style: AppTextStyles.noto(
            13,
            bold ? FontWeight.w700 : FontWeight.w500,
            color: bold ? AppColors.textPrimary : AppColors.textSecondary,
            lineHeight: 18,
          ),
        ),
        const Spacer(),
        Container(
          width: 14,
          height: 14,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.coin,
            borderRadius: BorderRadius.circular(7),
          ),
          child: Text(
            'C',
            style: AppTextStyles.noto(
              8,
              FontWeight.w700,
              color: AppColors.coinText,
              lineHeight: 14,
            ),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          value,
          style: AppTextStyles.noto(
            bold ? 15 : 13,
            FontWeight.w700,
            color: valueColor,
            lineHeight: bold ? 20 : 18,
          ),
        ),
      ],
    );
  }

  Widget _button(
    String text, {
    required Color background,
    required Color color,
    Color? border,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 50,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: background,
          border: border == null ? null : Border.all(color: border),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          text,
          style: AppTextStyles.noto(
            16,
            FontWeight.w700,
            color: color,
            lineHeight: 22,
          ),
        ),
      ),
    );
  }
}
