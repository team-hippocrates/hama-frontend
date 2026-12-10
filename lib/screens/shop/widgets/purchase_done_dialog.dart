import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../../../widgets/sticker_image.dart';

// 스티커 구매 완료 팝업 (피그마 "똑똑 SHOP - 스티커 구매 완료 팝업" 1186:2602, 318 너비)
// "보관함 보기"를 누르면 true, "확인"·바깥을 누르면 false/null
Future<bool?> showPurchaseDoneDialog(
  BuildContext context, {
  required String name,
  required String imageUrl,
  required int coinLeft,
}) {
  return showDialog<bool>(
    context: context,
    barrierColor: const Color(0x6B1E2A38), // rgba(30,42,56,0.42)
    // 뒤 화면은 피그마처럼 살짝 흐리게 (blur 2)
    builder: (context) => BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 2, sigmaY: 2),
      child: Dialog(
        backgroundColor: AppColors.surface,
        insetPadding: const EdgeInsets.symmetric(horizontal: 36),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        clipBehavior: Clip.antiAlias,
        child: SizedBox(
          width: 318,
          child: Stack(
            children: [
              // 그림 뒤 색종이 (200x40, 위에서 14)
              Positioned(
                top: 14,
                left: 0,
                right: 0,
                child: Center(
                  child: SvgPicture.asset(
                    'assets/icons/deco_confetti_popup.svg',
                    width: 200,
                    height: 40,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // 노란 네모 안 스티커 그림 (128x112, 그림 80.5x96)
                    Container(
                      width: 128,
                      height: 112,
                      alignment: Alignment.topCenter,
                      padding: const EdgeInsets.only(top: 12),
                      decoration: BoxDecoration(
                        color: AppColors.yellow,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: SizedBox(
                        width: 80.5,
                        height: 96,
                        child: StickerImage(name: name, imageUrl: imageUrl),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.blueLight,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '✓ 구매 완료',
                        style: AppTextStyles.noto(
                          12,
                          FontWeight.w700,
                          color: AppColors.blueDeep,
                          lineHeight: 16,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '$name 스티커를\n보관함에 넣었어요!',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.jua(21, lineHeight: 28),
                    ),
                    const SizedBox(height: 10),
                    _coinLeft(coinLeft),
                    const SizedBox(height: 18),
                    Row(
                      spacing: 8,
                      children: [
                        Expanded(
                          child: _button(
                            '보관함 보기',
                            background: AppColors.surface,
                            border: AppColors.inputBorder,
                            color: AppColors.textPrimary,
                            onTap: () => Navigator.of(context).pop(true),
                          ),
                        ),
                        Expanded(
                          child: _button(
                            '확인',
                            background: AppColors.blue,
                            color: AppColors.textOnButton,
                            onTap: () => Navigator.of(context).pop(false),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

// "남은 코인 (C) 109"
Widget _coinLeft(int coin) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
    decoration: BoxDecoration(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        Text(
          '남은 코인',
          style: AppTextStyles.noto(
            13,
            FontWeight.w500,
            color: AppColors.textSecondary,
            lineHeight: 18,
          ),
        ),
        Container(
          width: 16,
          height: 16,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.coin,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            'C',
            style: AppTextStyles.noto(
              9,
              FontWeight.w900,
              color: AppColors.coinText,
              lineHeight: 16,
            ),
          ),
        ),
        Text(
          '$coin',
          style: AppTextStyles.noto(14, FontWeight.w700, lineHeight: 19),
        ),
      ],
    ),
  );
}

Widget _button(
  String text, {
  required Color background,
  required Color color,
  Color? border,
  required VoidCallback onTap,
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
