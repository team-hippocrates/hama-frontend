import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../../../services/equipped_hama_service.dart';
import '../../../widgets/equipped_hama.dart';
import '../../../widgets/hama_backdrop.dart';

class ProfileCard extends StatelessWidget {
  const ProfileCard({
    super.key,
    required this.handle,
    required this.nickname,
    required this.chips,
    required this.onEditProfile,
  });

  final String handle; // "@hama-test"
  final String nickname;
  final List<String> chips; // "#6일 연속 출석" 같은 태그들
  final VoidCallback onEditProfile;

  @override
  Widget build(BuildContext context) {
    // 꾸미기에서 입힌 배경(밤하늘·벚꽃)이면 카드 전체가 그 배경으로 바뀌어요
    return ValueListenableBuilder<HamaBackdrop>(
      valueListenable: EquippedHamaService.backdrop,
      builder: (context, backdrop, _) => _card(backdrop),
    );
  }

  Widget _card(HamaBackdrop backdrop) {
    return Container(
      height: 186,
      clipBehavior: Clip.hardEdge,
      decoration: backdrop.decoration(28),
      child: Stack(
        children: [
          Positioned.fill(
            child: HamaBackdropDeco(
              backdrop: backdrop,
              moon: const Offset(196, 14),
            ),
          ),
          Positioned(
            top: -24,
            left: 218,
            child: backdrop == HamaBackdrop.basic
                ? SvgPicture.asset(
                    'assets/icons/deco_ellipse.svg',
                    width: 180,
                    height: 180,
                  )
                : Container(
                    width: 180,
                    height: 180,
                    decoration: BoxDecoration(
                      color: backdrop.circle,
                      shape: BoxShape.circle,
                    ),
                  ),
          ),
          Positioned(
            top: 22,
            left: 236,
            child: const EquippedHama(
              width: 112,
              height: 136,
              flipDressed: true,
            ),
          ),
          Positioned(
            top: 24,
            left: 22,
            right: 130,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  handle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.noto(
                    12,
                    FontWeight.w700,
                    color: backdrop.subText(AppColors.blueDeep),
                    lineHeight: 16,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  nickname,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.jua(
                    26,
                    lineHeight: 32,
                  ).copyWith(color: backdrop.text(AppColors.textPrimary)),
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [for (final text in chips) _Chip(text, backdrop)],
                ),
                const SizedBox(height: 18),
                GestureDetector(
                  onTap: onEditProfile,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(14, 8, 10, 8),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 4,
                      children: [
                        Text(
                          '프로필 수정',
                          style: AppTextStyles.noto(
                            13,
                            FontWeight.w700,
                            lineHeight: 18,
                          ),
                        ),
                        SvgPicture.asset(
                          'assets/icons/ic_chevron_small.svg',
                          width: 14,
                          height: 14,
                        ),
                      ],
                    ),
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

class _Chip extends StatelessWidget {
  const _Chip(this.text, this.backdrop);

  final String text;
  final HamaBackdrop backdrop;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: backdrop.chip(AppColors.yellowLight),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: AppTextStyles.noto(
          12,
          FontWeight.w700,
          color: backdrop.text(AppColors.blueDeep),
          lineHeight: 16,
        ),
      ),
    );
  }
}
