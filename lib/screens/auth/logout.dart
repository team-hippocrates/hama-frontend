import 'package:flutter/material.dart';
import '../../services/attendance_service.dart';
import '../../services/auth_service.dart';
import '../../services/review_reminder_service.dart';
import '../../services/review_service.dart';
import '../../services/statistics_service.dart';
import '../../services/user_service.dart';
import '../../services/wrong_note_service.dart';
import '../../widgets/confirm_dialog.dart';
import 'login_screen.dart';
import '../../services/equipped_hama_service.dart';

// 로그아웃하고 저장해 둔 사용자 정보를 지운 뒤 로그인 화면으로 (마이페이지 설정·프로필 수정에서 같이 써요)
Future<void> logoutAndGoToLogin(BuildContext context) async {
  await AuthService.signOut();
  UserService.clear();
  AttendanceService.clear();
  ReviewService.clear();
  EquippedHamaService.clear().ignore();
  ReviewReminderService.clear().ignore();
  WrongNoteService.clear();
  StatisticsService.clear();
  if (!context.mounted) return;
  Navigator.of(context).pushAndRemoveUntil(
    MaterialPageRoute(builder: (_) => const LoginScreen()),
    (route) => false,
  );
}

// 로그아웃 확인 팝업 → "로그아웃"을 누르면 로그아웃 (피그마 "마이페이지 - 로그아웃 확인 팝업")
Future<void> confirmLogout(BuildContext context) async {
  final ok = await showConfirmDialog(
    context,
    title: '로그아웃할까요?',
    message: '다시 로그인하면 모은 코인과 스티커는\n그대로 남아 있어요.',
    confirmText: '로그아웃',
  );
  if (ok == true && context.mounted) await logoutAndGoToLogin(context);
}

// 회원 탈퇴 확인 팝업 → 탈퇴 (DELETE /api/v1/users/me) → 로그아웃
// 팝업 문구는 피그마에 없어서 로그아웃 팝업 모양을 따라 만들었어요
Future<void> confirmDeleteAccount(BuildContext context) async {
  final ok = await showConfirmDialog(
    context,
    title: '정말 탈퇴할까요?',
    message: '모은 코인·스티커·학습 기록이 모두 지워지고\n다시 되돌릴 수 없어요.',
    confirmText: '탈퇴하기',
    image: 'assets/images/hama_wrong.png',
  );
  if (ok != true || !context.mounted) return;
  try {
    await UserService.deleteAccount();
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(e.toString())));
    }
    return;
  }
  if (!context.mounted) return;
  final messenger = ScaffoldMessenger.of(context);
  await logoutAndGoToLogin(context);
  messenger.showSnackBar(
    const SnackBar(content: Text('탈퇴했어요. 그동안 함께해 줘서 고마워요!')),
  );
}

// 비밀번호를 바꾼 뒤 "로그인하러 가기": 모든 기기에서 로그아웃하고 로그인 화면으로
Future<void> goToLoginAfterPasswordChange(BuildContext context) async {
  try {
    await AuthService.signOutAfterPasswordReset();
  } catch (_) {
    try {
      await AuthService.signOut();
    } catch (_) {}
  }
  UserService.clear();
  AttendanceService.clear();
  ReviewService.clear();
  EquippedHamaService.clear().ignore();
  ReviewReminderService.clear().ignore();
  WrongNoteService.clear();
  StatisticsService.clear();
  if (!context.mounted) return;
  Navigator.of(context).pushAndRemoveUntil(
    MaterialPageRoute(builder: (_) => const LoginScreen()),
    (route) => false,
  );
}
