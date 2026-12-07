import 'package:flutter/material.dart';
import '../../models/attendance.dart';
import '../../services/attendance_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import 'widgets/attendance_calendar.dart';
import 'widgets/reward_card.dart';
import 'widgets/streak_card.dart';

class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key});

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  @override
  void initState() {
    super.initState();
    _refresh();
  }

  // 들어올 때마다 출석 현황을 새로 받아와요 (방금 퀴즈를 맞혀 출석됐을 수 있어서)
  Future<void> _refresh() async {
    try {
      await AttendanceService.refresh();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: AttendanceService.status,
      builder: (context, attendance, _) => _buildContent(context, attendance),
    );
  }

  Widget _buildContent(BuildContext context, Attendance? attendance) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final streakDays = attendance?.streakDays ?? 0;
    final bonus = attendance?.nextBonus;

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
              StreakCard(
                streakDays: streakDays,
                captionPrefix: bonus?.prefix ?? '',
                captionHighlight: bonus?.highlight ?? '',
              ),
              const SizedBox(height: 14),
              AttendanceCalendar(
                today: today,
                attendedDates: attendance?.dates ?? const {},
              ),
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
