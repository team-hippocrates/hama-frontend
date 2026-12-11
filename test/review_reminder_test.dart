import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_hama/models/notification_settings.dart';
import 'package:smart_hama/services/review_reminder_service.dart';

void main() {
  final now = DateTime(2026, 12, 11, 15, 0);
  const on = NotificationSettings(); // 푸시·복습 켜짐, 20:00, 방해 금지 켜짐

  test('복습할 날마다 오늘의 퀴즈 시간에 알려요', () {
    final times = ReviewReminderService.plan(
      dueDays: [DateTime(2026, 12, 14), DateTime(2026, 12, 18)],
      hasDueNow: false,
      settings: on,
      now: now,
    );
    expect(times, [DateTime(2026, 12, 14, 20), DateTime(2026, 12, 18, 20)]);
  });

  test('밀린 복습이 있으면 오늘·내일도 알려요 (지난 시간은 빼요)', () {
    expect(
      ReviewReminderService.plan(
        dueDays: const [],
        hasDueNow: true,
        settings: on,
        now: now,
      ),
      [DateTime(2026, 12, 11, 20), DateTime(2026, 12, 12, 20)],
    );
    expect(
      ReviewReminderService.plan(
        dueDays: const [],
        hasDueNow: true,
        settings: on,
        now: DateTime(2026, 12, 11, 21),
      ),
      [DateTime(2026, 12, 12, 20)],
    );
  });

  test('푸시 알림이나 복습 알림이 꺼져 있으면 안 보내요', () {
    for (final s in [on.copyWith(push: false), on.copyWith(review: false)]) {
      expect(
        ReviewReminderService.plan(
          dueDays: [DateTime(2026, 12, 14)],
          hasDueNow: true,
          settings: s,
          now: now,
        ),
        isEmpty,
      );
    }
  });

  test('방해 금지 시간이면 오전 8시에 보내요', () {
    final late = on.copyWith(
      dailyQuizTime: const TimeOfDay(hour: 23, minute: 0),
    );
    expect(
      ReviewReminderService.plan(
        dueDays: [DateTime(2026, 12, 14)],
        hasDueNow: false,
        settings: late,
        now: now,
      ),
      [DateTime(2026, 12, 14, 8)],
    );
    expect(
      ReviewReminderService.plan(
        dueDays: [DateTime(2026, 12, 14)],
        hasDueNow: false,
        settings: late.copyWith(doNotDisturb: false),
        now: now,
      ),
      [DateTime(2026, 12, 14, 23)],
    );
  });
}
