import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // 배경
  static const Color background = Color(0xFFFAF9F4); // 화면 기본 배경
  static const Color surface = Colors.white; // 카드, 탭바

  // 노랑
  static const Color yellow = Color(0xFFFFFDA4); // 메인 카드, 코인 배지
  static const Color yellowLight = Color(0xFFFFFFF1); // 노랑 카드 안 태그

  // 파랑
  static const Color blue = Color(0xFF75A5CF); // 메인 버튼
  static const Color blueDeep = Color(0xFF3D6E98); // 강조 글자, 선택된 탭
  static const Color blueLight = Color(0xFFE6F0F8); // 복습 카드, 선택된 탭 배경
  static const Color blueDisabled = Color(0xFFC7DFF5); // 아직 못 누르는 버튼 ("제출하기")

  // 글자
  static const Color textPrimary = Color(0xFF1E2A38); // 기본 글자
  static const Color textSecondary = Color(0xFF5A6675); // 보조 글자, 선택 안 된 탭
  static const Color textOnButton = Color(0xFF13263A); // 하늘색 버튼 위 글자
  static const Color textHint = Color(0xFF8A93A0); // 입력칸 안내 문구
  static const Color inputBorder = Color(0xFFE6E3D8); // 입력칸 테두리
  static const Color divider = Color(0xFFD9D5C8); // "회원가입 | 비밀번호 찾기" 사이 선
  // 기타
  static const Color border = Color(0xFFEFECE3); // 카드 테두리
  static const Color coin = Color(0xFFF2D23C); // 코인 동그라미
  static const Color coinText = Color(0xFF7A5A00);
  static const Color danger = Color(0xFFB4483A); // "2일 지남" 같은 경고 글자
  static const Color chip = Color(0xFFF1EFE7); // 분야 태그 배경
  static const Color difficultyText = Color(0xFF6B6200); // "난이도 중" 태그 글자
  static const Color surfaceMuted = Color(0xFFF4F2EA); // 달력 이전/다음 달 버튼
  static const Color todayBorder = Color(0xFFE3D64A); // 오늘 날짜 테두리
  static const Color textCalendar = Color(0xFF3B4654); // 달력 날짜 글자
  static const Color textFuture = Color(0xFF6E7884); // 아직 안 온 날짜
  static const Color toggleOff = Color(0xFFDAD6CB); // 꺼진 토글 바탕
}
