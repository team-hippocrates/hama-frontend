import '../attendance/attendance_screen.dart';
import 'package:flutter/material.dart';
import '../../models/quiz.dart';
import '../../models/review_item.dart';
import '../../services/review_service.dart';
import '../main_screen.dart';
import '../mypage/wrong_note_screen.dart';
import '../quiz/quiz_play_screen.dart';
import '../../services/attendance_service.dart';
import '../../services/statistics_service.dart';
import '../../services/user_service.dart';
import 'widgets/home_header.dart';
import 'widgets/review_card.dart';
import 'widgets/stat_card.dart';
import 'widgets/today_quiz_card.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  Future<void> _startReviews(
    BuildContext context,
    List<DueReview> reviews,
  ) async {
    await playReviews(Navigator.of(context), reviews);
    // 복습을 맞히면 목록이 줄고 코인이 늘어서 다시 받아와요
    try {
      await Future.wait([
        ReviewService.refresh(),
        UserService.refresh(),
        StatisticsService.refresh(),
      ]);
    } catch (_) {}
  }

  String _reviewTitle(List<DueReview>? reviews) {
    if (reviews == null) return '복습할 문제를 불러오는 중이에요';
    if (reviews.isEmpty) return '오늘은 복습할 문제가 없어요';
    final today = DateTime.now();
    final overdue = reviews.where((r) => r.daysOverdue(today) > 0).length;
    return overdue > 0 ? '기한 지난 문제 $overdue개' : '오늘 복습할 문제 ${reviews.length}개';
  }

  ReviewItem _reviewRow(DueReview review) {
    final days = review.daysOverdue(DateTime.now());
    return ReviewItem(
      question: review.quiz.question,
      dueLabel: days > 0 ? '$days일 지남' : '오늘',
      isOverdue: days > 0,
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 닉네임·코인은 UserService 값이 바뀌면 자동으로 다시 그려져요
            ValueListenableBuilder(
              valueListenable: UserService.profile,
              builder: (context, profile, _) => ValueListenableBuilder(
                valueListenable: UserService.coin,
                builder: (context, coin, _) => HomeHeader(
                  nickname: profile?.displayName ?? '하마',
                  coin: coin,
                ),
              ),
            ),
            const SizedBox(height: 25),
            TodayQuizCard(
              // 풀던 문제가 있으면 그 문제로, 없으면 퀴즈 탭으로
              onContinue: () => MainScreen.continueQuiz(context),
            ),
            const SizedBox(height: 8),
            // 연속 출석 카드를 누르면 출석체크 화면으로 이동
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const AttendanceScreen(),
                      ),
                    ),
                    child: ValueListenableBuilder(
                      valueListenable: AttendanceService.status,
                      builder: (context, attendance, _) => StatCard(
                        label: '연속 출석',
                        value: attendance == null
                            ? '-'
                            : '${attendance.streakDays}일째',
                        caption: attendance?.nextBonus.short ?? '',
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                // 오늘 정답률 (재도전 포함 제출 기준, 서버 통계)
                Expanded(
                  child: ValueListenableBuilder(
                    valueListenable: StatisticsService.stats,
                    builder: (context, stats, _) {
                      final today = stats?.today;
                      return StatCard(
                        label: '오늘 정답률',
                        value: today == null ? '-' : '${today.accuracy}%',
                        caption: today == null
                            ? ''
                            : today.attemptCount == 0
                            ? '오늘은 아직 안 풀었어요'
                            : '${today.attemptCount}문제 중 '
                                  '${today.correctAttemptCount}문제 정답',
                      );
                    },
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),
            // 복습 카드를 누르면 밀린 것부터 차례로 복습해요
            ValueListenableBuilder(
              valueListenable: ReviewService.due,
              builder: (context, reviews, _) =>
                  reviews != null && reviews.isEmpty
                  // 복습할 문제가 없으면 피그마 "복습할 문제 없음" 카드
                  ? ReviewEmptyCard(
                      onWrongNote: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const WrongNoteScreen(),
                        ),
                      ),
                    )
                  : GestureDetector(
                      onTap: reviews == null || reviews.isEmpty
                          ? null
                          : () => _startReviews(context, reviews),
                      child: ReviewCard(
                        title: _reviewTitle(reviews),
                        items: [
                          for (final r in (reviews ?? const <DueReview>[]).take(
                            2,
                          ))
                            _reviewRow(r),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
