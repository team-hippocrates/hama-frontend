import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../../../widgets/primary_button.dart';
import '../../../services/equipped_hama_service.dart';
import '../../../widgets/equipped_hama.dart';
import '../../../widgets/hama_backdrop.dart';

class TodayQuizCard extends StatelessWidget {
  const TodayQuizCard({super.key, required this.onContinue});

  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    // 꾸미기에서 입힌 배경(밤하늘·벚꽃)이면 카드 전체가 그 배경으로 바뀌어요
    return ValueListenableBuilder<HamaBackdrop>(
      valueListenable: EquippedHamaService.backdrop,
      builder: (context, backdrop, _) => Container(
        height: 214,
        clipBehavior: Clip.hardEdge,
        decoration: backdrop.decoration(28),
        child: Stack(
          children: [
            Positioned.fill(
              child: HamaBackdropDeco(
                backdrop: backdrop,
                moon: const Offset(196, 18),
              ),
            ),
            // 오른쪽 위 흰 동그라미 장식
            Positioned(
              top: -30,
              right: -30,
              child: Container(
                width: 170,
                height: 170,
                decoration: BoxDecoration(
                  color: backdrop == HamaBackdrop.basic
                      ? Colors.white.withValues(alpha: 0.55)
                      : backdrop.circle,
                  shape: BoxShape.circle,
                ),
              ),
            ),
            // 꾸미기에서 입힌 하마 (안 입었으면 기본 하마)
            const Positioned(
              top: 8,
              right: 34,
              child: EquippedHama(width: 96, height: 117, flipDressed: true),
            ),
            // 글자 + 태그 + 버튼
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 28, 22, 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '오늘의 상식 한 입',
                    style: AppTextStyles.caption.copyWith(
                      color: backdrop.subText(AppColors.blueDeep),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '오늘 퀴즈 문제',
                    style: AppTextStyles.headline.copyWith(
                      color: backdrop.text(AppColors.textPrimary),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      _Tag('#4개 분야 랜덤', backdrop),
                      const SizedBox(width: 6),
                      _Tag('#AI 출제', backdrop),
                    ],
                  ),
                  const Spacer(),
                  PrimaryButton(
                    text: '이어서 풀기',
                    height: 52,
                    onPressed: onContinue,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// 노란 카드 안의 작은 태그
class _Tag extends StatelessWidget {
  const _Tag(this.text, this.backdrop);

  final String text;
  final HamaBackdrop backdrop;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 29,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: backdrop.chip(AppColors.yellowLight),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: AppTextStyles.caption.copyWith(
          color: backdrop.text(AppColors.blueDeep),
        ),
      ),
    );
  }
}
