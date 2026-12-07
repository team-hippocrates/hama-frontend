import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../services/auth_service.dart';
import '../../services/attendance_service.dart';
import '../../services/review_service.dart';
import '../../services/statistics_service.dart';
import '../../services/user_service.dart';
import '../../services/wrong_note_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../attendance/attendance_screen.dart';
import '../auth/logout.dart';
import '../main_screen.dart';
import '../quiz/quiz_play_screen.dart';
import '../shop/sticker_storage_screen.dart';
import 'notification_settings_screen.dart';
import 'profile_edit_screen.dart';
import 'wrong_note_screen.dart';
import 'widgets/mypage_menu.dart';
import 'widgets/mypage_stat_card.dart';
import 'widgets/profile_card.dart';

class MyPageScreen extends StatelessWidget {
  const MyPageScreen({super.key});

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
              confirmLogout(context);
            },
          ),
        ),
      ),
    );
  }

  // 복습 일정: 밀린 것부터 차례로 복습 (홈 복습 카드와 같아요)
  Future<void> _openReviews(BuildContext context) async {
    final reviews = ReviewService.due.value;
    if (reviews == null || reviews.isEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('오늘은 복습할 문제가 없어요')));
      return;
    }
    await playReviews(Navigator.of(context), reviews);
    try {
      await Future.wait([ReviewService.refresh(), UserService.refresh()]);
    } catch (_) {}
  }

  void _openWrongNote(BuildContext context) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const WrongNoteScreen()));
  }

  void _openAttendance(BuildContext context) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const AttendanceScreen()));
  }

  // 스티커 보관함: "샵 가기"를 누르면 닫고 샵 탭으로 옮겨요
  void _openStickerStorage(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => StickerStorageScreen(
          onGoShop: () => MainScreen.selectTab(context, 2),
        ),
      ),
    );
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
            ListenableBuilder(
              listenable: Listenable.merge([
                UserService.profile,
                AttendanceService.status,
                StatisticsService.stats,
              ]),
              builder: (context, _) => ProfileCard(
                handle: handle,
                nickname: UserService.profile.value?.displayName ?? '하마',
                chips: [
                  '#${AttendanceService.status.value?.streakDays ?? 0}일 연속 출석',
                  '#정답률 ${StatisticsService.stats.value?.total.accuracy ?? 0}%',
                ],
                onEditProfile: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const ProfileEditScreen()),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              spacing: 8,
              children: [
                Expanded(
                  child: ValueListenableBuilder(
                    valueListenable: StatisticsService.stats,
                    builder: (context, stats, _) => MyPageStatCard(
                      label: '푼 문제',
                      value: stats == null
                          ? '-'
                          : '${stats.total.solvedQuizCount}개',
                      caption: '이번 주 +${stats?.thisWeek.solvedQuizCount ?? 0}',
                    ),
                  ),
                ),
                Expanded(
                  child: ValueListenableBuilder(
                    valueListenable: WrongNoteService.notes,
                    builder: (context, notes, _) => MyPageStatCard(
                      label: '오답 노트',
                      value: notes == null ? '-' : '${notes.length}개',
                      caption: '복습 기다리는 중',
                      captionColor: AppColors.danger,
                      onTap: () => _openWrongNote(context),
                    ),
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
                      onTap: () => MainScreen.selectTab(context, 2),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            // 출석·복습 값이 바뀌면 메뉴 옆 숫자도 다시 그려요
            ListenableBuilder(
              listenable: Listenable.merge([
                AttendanceService.status,
                ReviewService.due,
                WrongNoteService.notes,
              ]),
              builder: (context, _) => MyPageMenu(
                items: [
                  MyPageMenuItem(
                    iconPath: 'assets/icons/ic_note.svg',
                    title: '오답 노트',
                    badge: (WrongNoteService.notes.value?.isEmpty ?? true)
                        ? null
                        : '${WrongNoteService.notes.value!.length}',
                    onTap: () => _openWrongNote(context),
                  ),
                  MyPageMenuItem(
                    iconPath: 'assets/icons/ic_review.svg',
                    title: '복습 일정',
                    trailingText: ReviewService.due.value == null
                        ? ''
                        : '오늘 ${ReviewService.due.value!.length}개',
                    onTap: () => _openReviews(context),
                  ),
                  MyPageMenuItem(
                    iconPath: 'assets/icons/ic_calendar.svg',
                    title: '출석 체크',
                    trailingText:
                        '${AttendanceService.status.value?.streakDays ?? 0}일째',
                    onTap: () => _openAttendance(context),
                  ),
                  MyPageMenuItem(
                    iconPath: 'assets/icons/ic_sticker.svg',
                    title: '스티커 보관함',
                    onTap: () => _openStickerStorage(context),
                  ),
                  MyPageMenuItem(
                    iconPath: 'assets/icons/ic_bell.svg',
                    title: '알림 설정',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const NotificationSettingsScreen(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
