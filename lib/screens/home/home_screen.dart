import '../attendance/attendance_screen.dart';
import 'package:flutter/material.dart';
import '../../models/review_item.dart';
import '../../services/attendance_service.dart';
import '../../services/user_service.dart';
import 'widgets/home_header.dart';
import 'widgets/review_card.dart';
import 'widgets/stat_card.dart';
import 'widgets/today_quiz_card.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  // TODO(백엔드): 정답률 API가 없어서 아직 가짜 값이에요
  static const _accuracy = 86;
  static const _todaySolved = 7;
  static const _todayCorrect = 6;

  // TODO(백엔드): 복습 목록 API 연결 후 실제 값으로 교체
  static const _overdueCount = 4;
  static const _reviewItems = [
    ReviewItem(question: '조선 최초의 한글 소설은?', dueLabel: '2일 지남', isOverdue: true),
    ReviewItem(question: '인플레이션의 뜻은?', dueLabel: '오늘', isOverdue: false),
  ];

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
              onContinue: () {
                // TODO: 퀴즈 화면으로 이동 (퀴즈 화면 만든 뒤 연결)
              },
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
                const Expanded(
                  child: StatCard(
                    label: '오늘 정답률',
                    value: '$_accuracy%',
                    caption: '$_todaySolved문제 중 $_todayCorrect문제 정답',
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),
            // TODO: 카드를 누르면 복습 화면으로 이동 (복습 화면 만든 뒤 연결)
            const ReviewCard(overdueCount: _overdueCount, items: _reviewItems),
          ],
        ),
      ),
    );
  }
}
