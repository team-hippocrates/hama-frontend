import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../theme/app_text_styles.dart';

// 마이페이지 하위 화면 위쪽: 뒤로 가기(24x24) + 제목 (피그마 "스티커 보관함", "알림 설정")
class SubPageHeader extends StatelessWidget {
  const SubPageHeader({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        GestureDetector(
          onTap: () => Navigator.of(context).pop(),
          behavior: HitTestBehavior.opaque,
          child: SizedBox(
            width: 24,
            height: 24,
            child: Padding(
              // 피그마: 24 칸 안에서 화살표가 왼쪽 8, 위 5 (+선 굵기 바깥 1.1)
              padding: const EdgeInsets.only(left: 6.9, top: 3.9),
              child: Align(
                alignment: Alignment.topLeft,
                child: SvgPicture.asset('assets/icons/ic_back.svg'),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Text(title, style: AppTextStyles.jua(24, lineHeight: 30)),
      ],
    );
  }
}
