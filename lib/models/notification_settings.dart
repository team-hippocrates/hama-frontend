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

  Map<String, dynamic> toJson() => {
    'push': push,
    'daily_quiz': dailyQuiz,
    'daily_quiz_time': dailyQuizTime.hour * 60 + dailyQuizTime.minute,
    'review': review,
    'attendance': attendance,
    'reward': reward,
    'event': event,
    'do_not_disturb': doNotDisturb,
  };

  // 저장된 값이 없거나 일부가 빠져 있으면 기본값을 써요
  factory NotificationSettings.fromJson(Map<String, dynamic> json) {
    const d = NotificationSettings();
    final minutes = json['daily_quiz_time'] as int?;
    return NotificationSettings(
      push: json['push'] as bool? ?? d.push,
      dailyQuiz: json['daily_quiz'] as bool? ?? d.dailyQuiz,
      dailyQuizTime: minutes == null
          ? d.dailyQuizTime
          : TimeOfDay(hour: minutes ~/ 60 % 24, minute: minutes % 60),
      review: json['review'] as bool? ?? d.review,
      attendance: json['attendance'] as bool? ?? d.attendance,
      reward: json['reward'] as bool? ?? d.reward,
      event: json['event'] as bool? ?? d.event,
      doNotDisturb: json['do_not_disturb'] as bool? ?? d.doNotDisturb,
    );
  }

  // "오후 8:00", "오전 9:05"
  static String formatTime(TimeOfDay time) {
    final period = time.hour < 12 ? '오전' : '오후';
    final hour = time.hour % 12 == 0 ? 12 : time.hour % 12;
    return '$period $hour:${time.minute.toString().padLeft(2, '0')}';
  }
}
