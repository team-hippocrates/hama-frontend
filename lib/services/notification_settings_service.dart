import '../models/notification_settings.dart';
import 'api_client.dart';

// 알림 설정 (서버에 계정별로 저장돼요)
class NotificationSettingsService {
  NotificationSettingsService._();

  // GET /api/v1/users/me/notifications
  static Future<NotificationSettings> load() async {
    final json = await ApiClient.get('/api/v1/users/me/notifications');
    return NotificationSettings.fromJson(json);
  }

  // PATCH /api/v1/users/me/notifications (화면 값 전체를 보내요)
  static Future<NotificationSettings> save(
    NotificationSettings settings,
  ) async {
    final json = await ApiClient.patch(
      '/api/v1/users/me/notifications',
      body: settings.toJson(),
    );
    return NotificationSettings.fromJson(json);
  }
}
