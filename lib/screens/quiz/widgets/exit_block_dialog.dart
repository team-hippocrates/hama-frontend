import 'dart:ui';
import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';

// 퀴즈 나가기 막기 팝업 (피그마 "퀴즈 - 나가기 막기 팝업" 1185:2454, 310 너비)
// 문제를 풀기 전에 닫기·뒤로 가기를 누르면 보여줘요. "계속 풀기"를 누르면 닫혀요
Future<void> showExitBlockDialog(BuildContext context) {
  return showDialog<void>(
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
                // 노란 네모 안 어깨를 으쓱하는 하마 (120x104, 그림 너비 100)
                Container(
                  width: 120,
                  height: 104,
                  alignment: Alignment.topCenter,
                  padding: const EdgeInsets.only(top: 12.67),
                  decoration: BoxDecoration(
                    color: AppColors.yellow,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Image.asset(
                    'assets/images/hama_shrug.png',
                    width: 100,
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFBECE8),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '잠깐만요!',
                    style: AppTextStyles.noto(
                      12,
                      FontWeight.w700,
                      color: AppColors.danger,
                      lineHeight: 16,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '문제를 풀어야\n나갈 수 있어요',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.jua(22, lineHeight: 29),
                ),
                const SizedBox(height: 8),
                Text(
                  '오늘의 퀴즈를 끝까지 풀어야 해요.\n답을 고르고 제출하면 나갈 수 있어요.',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.noto(
                    13,
                    FontWeight.w500,
                    color: AppColors.textSecondary,
                    lineHeight: 19,
                  ),
                ),
                const SizedBox(height: 18),
                GestureDetector(
                  onTap: () => Navigator.of(context).pop(),
                  child: Container(
                    height: 52,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.blue,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      '계속 풀기',
                      style: AppTextStyles.noto(
                        16,
                        FontWeight.w700,
                        color: AppColors.textOnButton,
                        lineHeight: 22,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
