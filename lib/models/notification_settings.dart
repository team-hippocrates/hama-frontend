import 'package:flutter/material.dart';

// 알림 설정 값 (피그마 "마이페이지 - 알림 설정"의 기본값 그대로)
class NotificationSettings {
  const NotificationSettings({
    this.push = true,
    this.dailyQuiz = true,
    this.dailyQuizTime = const TimeOfDay(hour: 20, minute: 0),
    this.review = true,
    this.attendance = true,
    this.reward = true,
    this.event = false,
    this.doNotDisturb = true,
  });

  final bool push; // 푸시 알림 받기 (끄면 모든 알림이 오지 않아요)
  final bool dailyQuiz; // 오늘의 퀴즈
  final TimeOfDay dailyQuizTime; // 오늘의 퀴즈 알림 시간
  final bool review; // 복습 알림
  final bool attendance; // 출석 체크 알림
  final bool reward; // 코인 · 보상 소식
  final bool event; // 이벤트 · 새 아이템
  final bool doNotDisturb; // 방해 금지 시간 (밤 10:00 ~ 오전 8:00)

  NotificationSettings copyWith({
    bool? push,
    bool? dailyQuiz,
    TimeOfDay? dailyQuizTime,
    bool? review,
    bool? attendance,
    bool? reward,
    bool? event,
    bool? doNotDisturb,
  }) => NotificationSettings(
    push: push ?? this.push,
    dailyQuiz: dailyQuiz ?? this.dailyQuiz,
    dailyQuizTime: dailyQuizTime ?? this.dailyQuizTime,
    review: review ?? this.review,
    attendance: attendance ?? this.attendance,
    reward: reward ?? this.reward,
    event: event ?? this.event,
    doNotDisturb: doNotDisturb ?? this.doNotDisturb,
  );

  // 서버 형식 (PATCH /api/v1/users/me/notifications, 시간은 KST "HH:MM")
  Map<String, dynamic> toJson() => {
    'push_enabled': push,
    'daily_quiz_enabled': dailyQuiz,
    'daily_quiz_time': _hhmm(dailyQuizTime),
    'review_enabled': review,
    'attendance_enabled': attendance,
    'coin_enabled': reward,
    'event_enabled': event,
    'quiet_hours_enabled': doNotDisturb,
  };

  // 빠진 값은 기본값으로 채워요
  factory NotificationSettings.fromJson(Map<String, dynamic> json) {
    const d = NotificationSettings();
    return NotificationSettings(
      push: json['push_enabled'] as bool? ?? d.push,
      dailyQuiz: json['daily_quiz_enabled'] as bool? ?? d.dailyQuiz,
      dailyQuizTime:
          _parseTime(json['daily_quiz_time'] as String?) ?? d.dailyQuizTime,
      review: json['review_enabled'] as bool? ?? d.review,
      attendance: json['attendance_enabled'] as bool? ?? d.attendance,
      reward: json['coin_enabled'] as bool? ?? d.reward,
      event: json['event_enabled'] as bool? ?? d.event,
      doNotDisturb: json['quiet_hours_enabled'] as bool? ?? d.doNotDisturb,
    );
  }

  static String _hhmm(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  static TimeOfDay? _parseTime(String? text) {
    final parts = text?.split(':');
    if (parts == null || parts.length < 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;
    return TimeOfDay(hour: h % 24, minute: m % 60);
  }

  // "오후 8:00", "오전 9:05"
  static String formatTime(TimeOfDay time) {
    final period = time.hour < 12 ? '오전' : '오후';
    final hour = time.hour % 12 == 0 ? 12 : time.hour % 12;
    return '$period $hour:${time.minute.toString().padLeft(2, '0')}';
  }
}
