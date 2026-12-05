import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/notification_settings.dart';
import 'auth_service.dart';

// 알림 설정을 기기에 저장하는 곳 (계정마다 따로)
// TODO(백엔드): 알림 설정 저장 API가 생기면 서버에 저장하도록 바꾸기
class NotificationSettingsStore {
  NotificationSettingsStore._();

  static String? get _key {
    final userId = AuthService.currentUserId;
    return userId == null ? null : 'notification_settings_$userId';
  }

  static Future<NotificationSettings> load() async {
    final key = _key;
    if (key == null) return const NotificationSettings();
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(key);
    if (raw == null) return const NotificationSettings();
    try {
      return NotificationSettings.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } catch (_) {
      await prefs.remove(key); // 기록이 망가졌으면 지우고 기본값으로
      return const NotificationSettings();
    }
  }

  static Future<void> save(NotificationSettings settings) async {
    final key = _key;
    if (key == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, jsonEncode(settings.toJson()));
  }
}
