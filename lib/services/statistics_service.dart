import 'package:flutter/foundation.dart';
import '../models/quiz_statistics.dart';
import 'api_client.dart';

// 홈·마이페이지가 같이 쓰는 학습 통계 (GET /api/v1/users/me/statistics)
// 화면에서는 ValueListenableBuilder 로 stats 를 지켜보면 돼요
class StatisticsService {
  StatisticsService._();

  static final stats = ValueNotifier<QuizStatistics?>(null); // 불러오기 전엔 null

  static Future<void> refresh() async {
    final json = await ApiClient.get('/api/v1/users/me/statistics');
    stats.value = QuizStatistics.fromJson(json);
  }

  // 로그아웃할 때 이전 사용자 정보를 지워요
  static void clear() => stats.value = null;
}
