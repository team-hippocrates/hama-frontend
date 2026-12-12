import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../models/hama_item.dart';
import '../theme/app_colors.dart';

// 하마 꾸미기 "배경" (기본 노랑 · 밤하늘 · 벚꽃)
// 꾸미기 미리보기 카드, 홈 오늘 퀴즈 카드, 마이페이지 프로필 카드가 같이 써요
// 밤하늘 953:2578, 벚꽃 1286:2659 (홈·마이페이지 카드는 피그마에 없어서 같은 색·장식으로 맞췄어요)
enum HamaBackdrop {
  basic,
  night,
  cherry;

  static const _night = ['밤하늘', 'night'];
  static const _cherry = ['벚꽃', 'cherry'];

  // 서버 배경 상품 → 배경 종류 (이름·주소로 찾아요, 모르면 기본)
  static HamaBackdrop of(HamaItem? item) {
    if (item == null) return basic;
    final key = '${item.name} ${item.imageUrl.toLowerCase()}';
    if (_night.any(key.contains)) return night;
    if (_cherry.any(key.contains)) return cherry;
    return basic;
  }

  // 어두운 배경이라 글자를 밝게 써야 해요
  bool get isDark => this == night;

  Color? get color => this == basic ? AppColors.yellow : null;

  Gradient? get gradient => switch (this) {
    night => const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xFF2B3A67), Color(0xFF5A6FA8)],
    ),
    cherry => const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xFFFDE7EF), Color(0xFFF8C9DA)],
    ),
    basic => null,
  };

  // 카드 바탕
  BoxDecoration decoration(double radius) => BoxDecoration(
    color: color,
    gradient: gradient,
    borderRadius: BorderRadius.circular(radius),
  );

  // 하마 뒤 동그라미 장식 색
  Color get circle => switch (this) {
    night => const Color(0x1FFFFFFF),
    cherry => const Color(0x8CFFFFFF),
    basic => Colors.white,
  };

  // 카드 위 글자 색 (밤하늘이면 흰색 계열)
  Color text(Color normal) => isDark ? Colors.white : normal;
  Color subText(Color normal) => isDark ? AppColors.blueDisabled : normal;

  // 태그·칩 바탕
  Color chip(Color normal) => isDark ? const Color(0x33FFFFFF) : normal;
}

// 카드 위에 깔 장식 (밤하늘: 별 + 달 / 벚꽃: 꽃잎), 기본이면 아무것도 없어요
// Stack 안에서 Positioned.fill 로 감싸 써요
class HamaBackdropDeco extends StatelessWidget {
  const HamaBackdropDeco({super.key, required this.backdrop, this.moon});

  final HamaBackdrop backdrop;
  final Offset? moon; // 달 위치 (카드 왼쪽 위 기준)

  @override
  Widget build(BuildContext context) {
    return switch (backdrop) {
      HamaBackdrop.night => Stack(
        children: [
          Positioned.fill(
            child: SvgPicture.asset(
              'assets/icons/deco_stars.svg',
              fit: BoxFit.fill,
            ),
          ),
          if (moon case final m?)
            Positioned(
              left: m.dx,
              top: m.dy,
              child: SvgPicture.asset(
                'assets/icons/deco_moon.svg',
                width: 30,
                height: 30,
              ),
            ),
        ],
      ),
      HamaBackdrop.cherry => SizedBox.expand(
        child: Image.asset('assets/images/deco_petals.png', fit: BoxFit.cover),
      ),
      HamaBackdrop.basic => const SizedBox.shrink(),
    };
  }
}
