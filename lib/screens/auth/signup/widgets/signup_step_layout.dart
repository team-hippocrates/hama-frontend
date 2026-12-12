import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../../theme/app_colors.dart';
import '../../../../theme/app_text_styles.dart';
import '../../../../widgets/primary_button.dart';

// 회원가입 한 단계 화면 틀 (피그마 "제작 재히야 이거야 이거" 회원가입 화면들 공통)
// 뒤로 가기 → 제목 2줄 → 설명 → 입력칸 → 맨 아래 "다음으로" 버튼
class SignupStepLayout extends StatelessWidget {
  const SignupStepLayout({
    super.key,
    required this.title,
    required this.subtitle,
    required this.child,
    required this.onBack,
    required this.onNext,
    this.nextText = '다음으로',
    this.titleLineHeight = 35.1,
    this.titleLetterSpacing = -0.6,
    this.subtitleStyle,
    this.contentGap = 63,
    this.disabledBackgroundColor,
    this.disabledForegroundColor,
  });

  final String title; // 두 줄 제목 (\n 으로 줄바꿈)
  final String subtitle;
  final Widget child; // 입력칸 영역
  final VoidCallback onBack;
  final VoidCallback? onNext; // null 이면 버튼이 눌리지 않아요
  final String nextText;
  final double titleLineHeight;
  final double titleLetterSpacing;
  final TextStyle? subtitleStyle;
  final double contentGap; // 설명 아래 ~ 입력칸 사이 (피그마 화면마다 달라요)
  // 못 누를 때 버튼 색 (비밀번호 찾기 화면: #C9DCEC / #7F93A6)
  final Color? disabledBackgroundColor;
  final Color? disabledForegroundColor;

  // 설명 문구 기본 모양 (Pretendard Medium 15 / 줄높이 24)
  static const defaultSubtitleStyle = TextStyle(
    fontFamily: 'Pretendard',
    fontSize: 15,
    fontWeight: FontWeight.w500,
    height: 24 / 15,
    color: AppColors.textSecondary,
  );

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    // 피그마 기준 뒤로 가기 버튼은 화면 위에서 66, 버튼은 아래에서 36 떨어져 있어요
    final top = math.max(66.0, padding.top + 16);
    final bottom = math.max(36.0, padding.bottom + 12);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(), // 빈 곳 누르면 키보드 내리기
        behavior: HitTestBehavior.opaque,
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: IntrinsicHeight(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(24, top, 24, bottom),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 뒤로 가기 (24x24 영역 안에 꺾쇠)
                      GestureDetector(
                        onTap: onBack,
                        behavior: HitTestBehavior.opaque,
                        child: SizedBox(
                          width: 24,
                          height: 24,
                          child: Center(
                            child: SvgPicture.asset(
                              'assets/icons/ic_back.svg',
                              width: 9.2,
                              height: 16.2,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 39),
                      Text(
                        title,
                        style: AppTextStyles.jua(
                          24,
                          lineHeight: titleLineHeight,
                        ).copyWith(letterSpacing: titleLetterSpacing),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        subtitle,
                        style: subtitleStyle ?? defaultSubtitleStyle,
                      ),
                      SizedBox(height: contentGap),
                      child,
                      const Spacer(),
                      const SizedBox(height: 24),
                      PrimaryButton(
                        text: nextText,
                        onPressed: onNext,
                        disabledBackgroundColor: disabledBackgroundColor,
                        disabledForegroundColor: disabledForegroundColor,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// 입력칸 위 라벨 ("이메일", "새 비밀번호" …)
class SignupFieldLabel extends StatelessWidget {
  const SignupFieldLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 20,
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(text, style: AppTextStyles.sectionLabel),
      ),
    );
  }
}

// 입력칸 오른쪽 노란 버튼 ("확인" → "완료")
class SignupCheckButton extends StatelessWidget {
  const SignupCheckButton({
    super.key,
    required this.text,
    required this.onPressed,
  });

  final String text;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 91.41,
      height: 52,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.yellow,
          foregroundColor: AppColors.textPrimary,
          padding: EdgeInsets.zero,
          textStyle: const TextStyle(
            fontFamily: 'Pretendard',
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: Text(text),
      ),
    );
  }
}

// 입력칸 아래 안내 ("✓ 사용할 수 있는 아이디예요" / 빨간 에러 문구)
class SignupHelperText extends StatelessWidget {
  const SignupHelperText({super.key, required this.text, this.isError = false});

  final String text;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontFamily: 'Pretendard',
      fontSize: 13,
      fontWeight: FontWeight.w500,
      color: isError ? AppColors.danger : AppColors.blueDeep,
    );
    return Row(
      children: [
        if (!isError) ...[
          SvgPicture.asset(
            'assets/icons/ic_check_small.svg',
            width: 16,
            height: 16,
          ),
          const SizedBox(width: 6),
        ],
        Flexible(child: Text(text, style: style)),
      ],
    );
  }
}
