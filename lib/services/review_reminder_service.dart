import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../models/notification_settings.dart';
import 'notification_settings_service.dart';
import 'review_service.dart';

// 복습할 날 기기 알림 (앱을 설치한 안드로이드·iOS 에서만, 웹은 안 울려요)
// - 서버는 처음 맞힌 날로부터 0·3·7·14·30일에 복습 일정을 만들어요
//   → 앞으로의 일정을 주는 API 가 없어서, 맞힐 때 3·7·14·30일 뒤 날짜를 기기에 적어 둬요
// - 밀린 복습이 있으면 오늘(시간이 지났으면 내일)도 알려요
// - 시간은 알림 설정의 "오늘의 퀴즈" 시간, 방해 금지 시간(밤 10시 ~ 오전 8시)이면 오전 8시
// - 푸시 알림·복습 알림 중 하나라도 꺼져 있으면 예약을 모두 지워요
class ReviewReminderService {
  ReviewReminderService._();

  static const _daysKey = 'review_reminder_days';
  static const _firstId = 7000; // 복습 알림 id 7000 ~ 7059
  static const _maxCount = 60;
  static const reviewOffsets = [3, 7, 14, 30];

  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;
  static bool _asked = false;
  static NotificationSettings? _settings;

  // 알림 보낼 시각 목록 (테스트하기 쉽게 따로 계산해요)
  static List<DateTime> plan({
    required Iterable<DateTime> dueDays,
    required bool hasDueNow,
    required NotificationSettings settings,
    required DateTime now,
  }) {
    if (!settings.push || !settings.review) return const [];
    final today = DateTime(now.year, now.month, now.day);
    final days = {
      for (final d in dueDays) DateTime(d.year, d.month, d.day),
      if (hasDueNow) ...[today, today.add(const Duration(days: 1))],
    };
    final time = _sendTime(settings);
    final times = [
      for (final d in days)
        DateTime(d.year, d.month, d.day, time.hour, time.minute),
    ].where((t) => t.isAfter(now)).toList()..sort();
    return times.take(_maxCount).toList();
  }

  static TimeOfDay _sendTime(NotificationSettings s) {
    final t = s.dailyQuizTime;
    final quiet = t.hour >= 22 || t.hour < 8;
    return s.doNotDisturb && quiet ? const TimeOfDay(hour: 8, minute: 0) : t;
  }

  // 문제를 처음 맞혔을 때 (복습을 틀렸다가 맞혀 일정이 처음부터 다시 시작될 때도)
  static Future<void> onLearned() async {
    if (kIsWeb) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final days = <String>{
        ...(prefs.getStringList(_daysKey) ?? const <String>[]),
        for (final n in reviewOffsets) _key(today.add(Duration(days: n))),
      };
      await prefs.setStringList(_daysKey, days.toList()..sort());
      await sync();
    } catch (e) {
      debugPrint('복습 알림 날짜 저장 실패: $e');
    }
  }

  // 지금 설정·복습 목록에 맞춰 알림 예약을 다시 해요
  static Future<void> sync({NotificationSettings? settings}) async {
    if (kIsWeb) return;
    try {
      final s =
          settings ?? _settings ?? await NotificationSettingsService.load();
      _settings = s;
      await _init();

      final prefs = await SharedPreferences.getInstance();
      final now = DateTime.now();
      final today = _key(now);
      // 지난 날짜는 지워요
      final saved = [
        for (final d in prefs.getStringList(_daysKey) ?? const <String>[])
          if (d.compareTo(today) >= 0) d,
      ];
      await prefs.setStringList(_daysKey, saved);

      final times = plan(
        dueDays: saved.map(DateTime.parse),
        hasDueNow: ReviewService.due.value?.isNotEmpty ?? false,
        settings: s,
        now: now,
      );

      for (var i = 0; i < _maxCount; i++) {
        await _plugin.cancel(id: _firstId + i);
      }
      if (times.isEmpty) return;
      if (!await _askPermission()) return;

      for (final (i, t) in times.indexed) {
        await _plugin.zonedSchedule(
          id: _firstId + i,
          title: '복습할 시간이에요!',
          body: '오늘 다시 풀어 볼 문제가 있어요. 잊기 전에 복습해요.',
          scheduledDate: tz.TZDateTime.from(t, tz.local),
          notificationDetails: const NotificationDetails(
            android: AndroidNotificationDetails(
              'review',
              '복습 알림',
              channelDescription: '복습할 문제가 생기면 알려드려요',
            ),
            iOS: DarwinNotificationDetails(),
          ),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
    } catch (e) {
      debugPrint('복습 알림 예약 실패: $e');
    }
  }

  // 로그아웃: 예약·저장한 날짜를 모두 지워요
  static Future<void> clear() async {
    _settings = null;
    if (kIsWeb) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_daysKey);
      await _init();
      for (var i = 0; i < _maxCount; i++) {
        await _plugin.cancel(id: _firstId + i);
      }
    } catch (e) {
      debugPrint('복습 알림 지우기 실패: $e');
    }
  }

  static String _key(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  static Future<void> _init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Seoul'));
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
    _ready = true;
  }

  // 알림 권한 (안드로이드 13+·iOS 는 처음 한 번 물어봐요)
  static Future<bool> _askPermission() async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null) {
      if (_asked) return await android.areNotificationsEnabled() ?? true;
      _asked = true;
      return await android.requestNotificationsPermission() ?? true;
    }
    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    if (ios != null) {
      _asked = true;
      return await ios.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          ) ??
          false;
    }
    return true;
  }
}
