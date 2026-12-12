import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../../../widgets/equipped_hama.dart';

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
    return Container(
      height: 186,
      clipBehavior: Clip.hardEdge,
      decoration: BoxDecoration(
        color: AppColors.yellow,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -24,
            left: 218,
            child: SvgPicture.asset(
              'assets/icons/deco_ellipse.svg',
              width: 180,
              height: 180,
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
                    color: AppColors.blueDeep,
                    lineHeight: 16,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  nickname,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.jua(26, lineHeight: 32),
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: chips.map((text) => _Chip(text)).toList(),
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
  const _Chip(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.yellowLight,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: AppTextStyles.noto(
          12,
          FontWeight.w700,
          color: AppColors.blueDeep,
          lineHeight: 16,
        ),
      ),
    );
  }
}
