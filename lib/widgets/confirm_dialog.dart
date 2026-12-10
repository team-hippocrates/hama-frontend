import 'dart:ui';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

// 확인 팝업 (피그마 "마이페이지 - 로그아웃 확인 팝업" 1186:2465, 310 너비)
// 오른쪽 버튼을 누르면 true, 취소·바깥을 누르면 false/null
Future<bool?> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmText,
  String image = 'assets/images/sticker_sleepy.png',
}) {
  return showDialog<bool>(
    context: context,
    barrierColor: const Color(0x6B1E2A38), // rgba(30,42,56,0.42)
    // 뒤 화면은 피그마처럼 살짝 흐리게 (blur 2)
    builder: (context) => BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 2, sigmaY: 2),
      child: Dialog(
        backgroundColor: AppColors.surface,
        insetPadding: const EdgeInsets.symmetric(horizontal: 40),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: SizedBox(
          width: 310,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // 하늘색 네모 안 하마 (104x96, 그림 96x54.6)
                Container(
                  width: 104,
                  height: 96,
                  alignment: Alignment.topCenter,
                  padding: const EdgeInsets.only(top: 26.7),
                  decoration: BoxDecoration(
                    color: AppColors.blueLight,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Image.asset(
                    image,
                    width: 96,
                    height: 54.6,
                    fit: BoxFit.contain,
                  ),
                ),
                const SizedBox(height: 14),
                Text(title, style: AppTextStyles.jua(22, lineHeight: 29)),
                const SizedBox(height: 8),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.noto(
                    13,
                    FontWeight.w500,
                    color: AppColors.textSecondary,
                    lineHeight: 19,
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
                        confirmText,
                        background: AppColors.blue,
                        color: AppColors.textOnButton,
                        onTap: () => Navigator.of(context).pop(true),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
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
