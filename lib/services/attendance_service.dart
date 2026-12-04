import 'package:flutter/foundation.dart';
import '../models/attendance.dart';
import 'api_client.dart';

// 홈·출석 화면이 같이 쓰는 출석 현황
// 화면에서는 ValueListenableBuilder 로 status 값을 지켜보면 돼요
class AttendanceService {
  AttendanceService._();

  static final status = ValueNotifier<Attendance?>(null); // 불러오기 전엔 null

  // 출석 현황 다시 받아오기 (GET /api/v1/attendance/me)
  static Future<void> refresh() async {
    final json = await ApiClient.get('/api/v1/attendance/me');
    status.value = Attendance.fromJson(json);
  }

  // 로그아웃할 때 이전 사용자 정보를 지워요
  static void clear() => status.value = null;
}
