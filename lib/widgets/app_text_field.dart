import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    required this.hint,
    this.controller,
    this.focusNode,
    this.obscureText = false,
    this.keyboardType,
    this.height,
    this.horizontalPadding = 16,
    this.suffix,
    this.onChanged,
    this.inputFormatters,
    this.maxLength,
    this.textInputAction,
    this.onSubmitted,
    this.autofocus = false,
  });

  final String hint; // 안내 문구
  final TextEditingController? controller; // 입력한 글자를 꺼내 쓰는 도구
  final FocusNode? focusNode; // 엔터로 다음 칸에 옮겨 갈 때 써요
  final bool obscureText; // true면 비밀번호처럼 ●●● 로 가림
  final TextInputType? keyboardType; // 키보드 종류 (이메일, 숫자 등)
  final double? height; // 입력칸 높이 (없으면 글자 크기에 맞춰요)
  final double horizontalPadding; // 왼쪽·오른쪽 여백
  final Widget? suffix; // 오른쪽 아이콘 (비밀번호 보기 눈 아이콘 등)
  final ValueChanged<String>? onChanged; // 글자가 바뀔 때마다 실행
  final List<TextInputFormatter>? inputFormatters; // 입력 모양 맞추기 (예: 2000.01.01)
  final int? maxLength; // 최대 글자 수
  final TextInputAction? textInputAction; // 키보드 엔터 버튼 모양 (다음, 완료 등)
  final ValueChanged<String>? onSubmitted; // 엔터를 눌렀을 때 실행
  final bool autofocus; // 화면이 열리면 바로 입력할 수 있게

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      focusNode: focusNode,
      obscureText: obscureText,
      keyboardType: keyboardType,
      onChanged: onChanged,
      textInputAction: textInputAction,
      onSubmitted: onSubmitted,
      autofocus: autofocus,
      inputFormatters: [
        if (maxLength != null) LengthLimitingTextInputFormatter(maxLength),
        ...?inputFormatters,
      ],
      textAlignVertical: TextAlignVertical.center,
      style: AppTextStyles.input,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: AppTextStyles.input.copyWith(color: AppColors.textHint),
        filled: true,
        fillColor: AppColors.surface,
        hoverColor: AppColors.surface, // 웹에서 마우스 올려도 회색으로 안 바뀌게
        constraints: height == null
            ? null
            : BoxConstraints.tightFor(height: height),
        contentPadding: EdgeInsets.symmetric(
          horizontal: horizontalPadding,
          vertical: height == null ? 15 : 0,
        ),
        suffixIcon: suffix == null
            ? null
            : Padding(
                padding: EdgeInsets.only(right: horizontalPadding),
                child: suffix,
              ),
        suffixIconConstraints: const BoxConstraints(),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.inputBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.blue, width: 1.5),
        ),
      ),
    );
  }
}
