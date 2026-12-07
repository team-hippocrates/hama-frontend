import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_hama/models/notification_settings.dart';

void main() {
  test('기본값은 피그마와 같아요 (이벤트만 꺼짐, 오후 8:00)', () {
    const s = NotificationSettings();
    expect(s.push && s.dailyQuiz && s.review && s.attendance, isTrue);
    expect(s.reward && s.doNotDisturb, isTrue);
    expect(s.event, isFalse);
    expect(NotificationSettings.formatTime(s.dailyQuizTime), '오후 8:00');
  });

  test('저장했다 불러오면 값이 그대로예요', () {
    final s = const NotificationSettings().copyWith(
      push: false,
      event: true,
      dailyQuizTime: const TimeOfDay(hour: 9, minute: 5),
    );
    final back = NotificationSettings.fromJson(s.toJson());
    expect(back.push, isFalse);
    expect(back.event, isTrue);
    expect(NotificationSettings.formatTime(back.dailyQuizTime), '오전 9:05');
  });

  test('빠진 값은 기본값으로 채워요', () {
    final s = NotificationSettings.fromJson({'event_enabled': true});
    expect(s.event, isTrue);
    expect(s.push, isTrue);
  });

  test('서버 형식: 시간은 HH:MM', () {
    final json = const NotificationSettings()
        .copyWith(dailyQuizTime: const TimeOfDay(hour: 9, minute: 5))
        .toJson();
    expect(json['daily_quiz_time'], '09:05');
    expect(json['coin_enabled'], isTrue);
    expect(json['quiet_hours_enabled'], isTrue);
  });

  test('자정·정오 시간 표시', () {
    expect(
      NotificationSettings.formatTime(const TimeOfDay(hour: 0, minute: 0)),
      '오전 12:00',
    );
    expect(
      NotificationSettings.formatTime(const TimeOfDay(hour: 12, minute: 30)),
      '오후 12:30',
    );
  });
}
