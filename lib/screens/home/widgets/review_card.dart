import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../models/review_item.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';

class ReviewCard extends StatelessWidget {
  const ReviewCard({super.key, required this.title, required this.items});

  final String title; // "기한 지난 문제 4개"
  final List<ReviewItem> items; // 카드에 보여줄 복습 문제들

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 17, 18, 18),
      decoration: BoxDecoration(
        color: AppColors.blueLight,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '복습할 시간이에요',
            style: AppTextStyles.label.copyWith(color: AppColors.blueDeep),
          ),
          const SizedBox(height: 8),
          Text(title, style: AppTextStyles.cardTitle),
          if (items.isNotEmpty) const SizedBox(height: 10),
          Column(
            spacing: 8,
            children: items.map((item) => _ReviewRow(item: item)).toList(),
          ),
        ],
      ),
    );
  }
}

// 복습 문제 한 줄 (흰 바탕)
class _ReviewRow extends StatelessWidget {
  const _ReviewRow({required this.item});

  final ReviewItem item;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              item.question,
              style: AppTextStyles.body,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            item.dueLabel,
            style: AppTextStyles.caption.copyWith(
              color: item.isOverdue
                  ? AppColors.danger
                  : AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

// 복습할 문제가 없을 때 카드 (피그마 "홈 - 복습할 문제 없음" 1184:2471, 350x183)
class ReviewEmptyCard extends StatelessWidget {
  const ReviewEmptyCard({super.key, required this.onWrongNote});

  final VoidCallback onWrongNote; // "오답 노트 보기"

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 183,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.blueLight,
        borderRadius: BorderRadius.circular(24),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // 피그마 카드 폭 350 기준, 오른쪽 그림은 오른쪽 끝에 맞춰요
          final shift = constraints.maxWidth - 350;
          return Stack(
            children: [
              Positioned(
                left: 200 + shift,
                top: 40,
                child: Container(
                  width: 170,
                  height: 170,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.7),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              Positioned(
                left: 192 + shift,
                top: 86,
                child: Image.asset(
                  'assets/images/hama_sleep_card.png',
                  width: 150,
                  height: 96.133,
                  fit: BoxFit.fill,
                ),
              ),
              Positioned(
                left: 300 + shift,
                top: 56,
                child: Text(
                  'Z z',
                  style: AppTextStyles.jua(
                    18,
                    color: const Color(0xFF9DC3E6),
                    lineHeight: 22,
                  ),
                ),
              ),
              Positioned(
                left: 18,
                top: 17,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '✓ 복습 완료',
                        style: AppTextStyles.noto(
                          12,
                          FontWeight.w700,
                          color: AppColors.blueDeep,
                          lineHeight: 16,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '복습할 문제가 없어요',
                      style: AppTextStyles.jua(21, lineHeight: 26),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '틀린 문제가 생기면\n여기에서 다시 알려드릴게요',
                      style: AppTextStyles.noto(
                        13,
                        FontWeight.w500,
                        color: AppColors.textSecondary,
                        lineHeight: 19,
                      ),
                    ),
                    const SizedBox(height: 16),
                    GestureDetector(
                      onTap: onWrongNote,
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(12, 8, 10, 8),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          spacing: 2,
                          children: [
                            Text(
                              '오답 노트 보기',
                              style: AppTextStyles.noto(
                                13,
                                FontWeight.w700,
                                lineHeight: 18,
                              ),
                            ),
                            SvgPicture.asset(
                              'assets/icons/ic_chevron_small.svg',
                              width: 13,
                              height: 13,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
