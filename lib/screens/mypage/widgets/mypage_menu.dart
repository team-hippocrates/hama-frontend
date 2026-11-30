import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';

class MyPageMenuItem {
  const MyPageMenuItem({
    required this.iconPath,
    required this.title,
    this.trailingText,
    this.badge,
    this.onTap,
  });

  final String iconPath; // SVG 아이콘 경로
  final String title;
  final String? trailingText;
  final String? badge;
  final VoidCallback? onTap;
}

class MyPageMenu extends StatelessWidget {
  const MyPageMenu({super.key, required this.items});

  final List<MyPageMenuItem> items;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 10, 8, 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D1F334D),
            blurRadius: 18,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: items.map((item) => _MenuRow(item: item)).toList(),
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({required this.item});

  final MyPageMenuItem item;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: item.onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        child: Row(
          spacing: 12,
          children: [
            Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.blueLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: SvgPicture.asset(item.iconPath, width: 18, height: 18),
            ),
            Expanded(
              child: Text(
                item.title,
                style: AppTextStyles.noto(15, FontWeight.w700, lineHeight: 20),
              ),
            ),
            if (item.badge != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.danger,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  item.badge!,
                  style: AppTextStyles.noto(
                    12,
                    FontWeight.w700,
                    color: Colors.white,
                    lineHeight: 16,
                  ),
                ),
              ),
            if (item.trailingText != null)
              Text(
                item.trailingText!,
                style: AppTextStyles.noto(
                  13,
                  FontWeight.w500,
                  color: AppColors.textSecondary,
                  lineHeight: 18,
                ),
              ),
            SvgPicture.asset(
              'assets/icons/ic_chevron.svg',
              width: 16,
              height: 16,
            ),
          ],
        ),
      ),
    );
  }
}
