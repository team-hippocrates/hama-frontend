import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import 'widgets/attendance_calendar.dart';
import 'widgets/reward_card.dart';
import 'widgets/streak_card.dart';

class AttendanceScreen extends StatelessWidget {
  const AttendanceScreen({super.key});

  // TODO(백엔드): 출석 API 연결 후 실제 값으로 교체
  static const _streakDays = 6;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    // TODO(백엔드): 출석한 날짜 목록 API로 교체 (지금은 오늘까지 6일 연속 가짜 데이터)
    final attendedDates = {
      for (var i = 0; i < _streakDays; i++)
        DateTime(today.year, today.month, today.day - i),
    };

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: const Icon(
                      Icons.arrow_back_ios_new,
                      size: 22,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(width: 28),
                  Text(
                    '출석체크',
                    style: AppTextStyles.headline.copyWith(fontSize: 26),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              // TODO(백엔드): 다음 보너스 문구도 서버 값으로 교체
              const StreakCard(
                streakDays: _streakDays,
                captionPrefix: '내일 출석하면 7일 보너스 ',
                captionHighlight: '+5 코인',
              ),
              const SizedBox(height: 14),
              AttendanceCalendar(today: today, attendedDates: attendedDates),
              const SizedBox(height: 14),
              const Row(
                spacing: 8,
                children: [
                  Expanded(
                    child: RewardCard(label: '매일 출석', reward: '+2'),
                  ),
                  Expanded(
                    child: RewardCard(
                      label: '7일 연속',
                      reward: '+5',
                      highlighted: true,
                    ),
                  ),
                  Expanded(
                    child: RewardCard(label: '30일 연속', reward: '+10'),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Center(
                child: Text(
                  '퀴즈를 1문제 이상 풀면 출석으로 인정돼요.',
                  style: AppTextStyles.caption.copyWith(
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
