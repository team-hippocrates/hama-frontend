import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../services/auth_service.dart';
import '../../services/attendance_service.dart';
import '../../services/review_service.dart';
import '../../services/user_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../attendance/attendance_screen.dart';
import '../auth/login_screen.dart';
import 'widgets/mypage_menu.dart';
import 'widgets/mypage_stat_card.dart';
import 'widgets/profile_card.dart';

class MyPageScreen extends StatelessWidget {
  const MyPageScreen({super.key});

  // TODO(백엔드): 통계 API 연결 후 실제 값으로 교체 (닉네임·코인은 UserService 에서 받아와요)
  static const _streakDays = 6;
  static const _accuracy = 86;
  static const _solvedCount = 42;
  static const _solvedThisWeek = 12;
  static const _wrongCount = 4;
  static const _reviewToday = 2;

  Future<void> _logout(BuildContext context) async {
    await AuthService.signOut();
    UserService.clear();
    AttendanceService.clear();
    ReviewService.clear();
    if (!context.mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  void _openSettings(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: ListTile(
            leading: const Icon(Icons.logout, color: AppColors.danger),
            title: Text(
              '로그아웃',
              style: AppTextStyles.noto(
                15,
                FontWeight.w700,
                color: AppColors.danger,
              ),
            ),
            onTap: () {
              Navigator.of(sheetContext).pop();
              _logout(context);
            },
          ),
        ),
      ),
    );
  }

  void _openAttendance(BuildContext context) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const AttendanceScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final email = AuthService.currentEmail ?? '';
    final handle = '@${email.split('@').first}';

    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 제목 + 설정 버튼 (높이 44)
            SizedBox(
              height: 44,
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '마이페이지',
                      style: AppTextStyles.jua(24, lineHeight: 30),
                    ),
                  ),
                  GestureDetector(
                    onTap: () => _openSettings(context),
                    child: Container(
                      width: 44,
                      height: 44,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.border),
                      ),
                      child: SvgPicture.asset(
                        'assets/icons/ic_settings.svg',
                        width: 20,
                        height: 20,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            ValueListenableBuilder(
              valueListenable: UserService.profile,
              builder: (context, profile, _) => ProfileCard(
                handle: handle,
                nickname: profile?.displayName ?? '하마',
                chips: const ['#$_streakDays일 연속 출석', '#정답률 $_accuracy%'],
                onEditProfile: () {
                  // TODO: 프로필 수정 화면으로 이동
                },
              ),
            ),
            const SizedBox(height: 12),
            Row(
              spacing: 8,
              children: [
                const Expanded(
                  child: MyPageStatCard(
                    label: '푼 문제',
                    value: '$_solvedCount개',
                    caption: '이번 주 +$_solvedThisWeek',
                  ),
                ),
                const Expanded(
                  child: MyPageStatCard(
                    label: '오답 노트',
                    value: '$_wrongCount개',
                    caption: '복습 기다리는 중',
                    captionColor: AppColors.danger,
                  ),
                ),
                Expanded(
                  child: ValueListenableBuilder(
                    valueListenable: UserService.coin,
                    builder: (context, coin, _) => MyPageStatCard(
                      label: '보유 코인',
                      value: coin?.toString() ?? '-',
                      caption: '샵에서 쓰기 ›',
                      highlighted: true,
                      onTap: () {
                        // TODO: 샵 탭으로 이동
                      },
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            MyPageMenu(
              items: [
                MyPageMenuItem(
                  iconPath: 'assets/icons/ic_note.svg',
                  title: '오답 노트',
                  badge: '$_wrongCount',
                  onTap: () {
                    // TODO: 오답 노트 화면으로 이동
                  },
                ),
                MyPageMenuItem(
                  iconPath: 'assets/icons/ic_review.svg',
                  title: '복습 일정',
                  trailingText: '오늘 $_reviewToday개',
                  onTap: () {
                    // TODO: 복습 화면으로 이동
                  },
                ),
                MyPageMenuItem(
                  iconPath: 'assets/icons/ic_calendar.svg',
                  title: '출석 체크',
                  trailingText: '$_streakDays일째',
                  onTap: () => _openAttendance(context),
                ),
                MyPageMenuItem(
                  iconPath: 'assets/icons/ic_sticker.svg',
                  title: '스티커 보관함',
                  onTap: () {
                    // TODO: 스티커 보관함 화면으로 이동
                  },
                ),
                MyPageMenuItem(
                  iconPath: 'assets/icons/ic_bell.svg',
                  title: '알림 설정',
                  onTap: () {
                    // TODO: 알림 설정 화면으로 이동
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
