import 'package:flutter/material.dart';
import '../../services/attendance_service.dart';
import '../../services/auth_service.dart';
import '../../services/review_service.dart';
import '../../services/user_service.dart';
import '../../services/wrong_note_service.dart';
import 'login_screen.dart';

// 로그아웃하고 저장해 둔 사용자 정보를 지운 뒤 로그인 화면으로 (마이페이지 설정·프로필 수정에서 같이 써요)
Future<void> logoutAndGoToLogin(BuildContext context) async {
  await AuthService.signOut();
  UserService.clear();
  AttendanceService.clear();
  ReviewService.clear();
  WrongNoteService.clear();
  if (!context.mounted) return;
  Navigator.of(context).pushAndRemoveUntil(
    MaterialPageRoute(builder: (_) => const LoginScreen()),
    (route) => false,
  );
}
