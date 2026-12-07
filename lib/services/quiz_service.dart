import '../models/quiz.dart';
import '../models/quiz_options.dart';
import 'api_client.dart';

class QuizService {
  QuizService._();

  // 다음 문제 받기 (GET /api/v1/quizzes/next?type=ox|multiple_choice&difficulty=)
  // 난이도는 새 문제를 고를 때만 써요 (풀던 문제가 있으면 그 문제가 와요)
  static Future<Quiz> fetchNext(
    QuizType type, {
    QuizDifficulty? difficulty,
  }) async {
    try {
      return await _fetch(type.apiValue, difficulty);
    } on ApiException catch (e) {
      // 409: 다른 유형의 퀴즈를 풀던 중이면 그 문제를 먼저 이어서 풀어요
      final detail = e.detail;
      if (e.statusCode == 409 &&
          detail is Map &&
          detail['active_quiz_type'] is String) {
        return _fetch(detail['active_quiz_type'] as String, null);
      }
      // 404: 이 유형은 남은 문제를 다 풀었어요 (서버는 이미 푼 문제를 다시 내지 않아요)
      if (e.statusCode == 404) {
        throw ApiException(
          noMoreQuizMessage(type),
          statusCode: 404,
          detail: e.detail,
        );
      }
      rethrow;
    }
  }

  static String noMoreQuizMessage(QuizType type) =>
      '${type.title} 문제를 모두 풀었어요! 새 문제가 곧 추가돼요';

  static Future<Quiz> _fetch(String apiType, QuizDifficulty? difficulty) async {
    final json = await ApiClient.get(
      '/api/v1/quizzes/next',
      query: {'type': apiType, 'difficulty': ?difficulty?.apiValue},
    );
    return Quiz.fromJson(json);
  }

  // 풀던 문제 (GET /api/v1/quizzes/active) — 없으면 null
  static Future<Quiz?> fetchActive() async {
    final json = await ApiClient.get('/api/v1/quizzes/active');
    return json['quiz'] is Map<String, dynamic> ? Quiz.fromJson(json) : null;
  }

  // 복습할 문제 목록 (GET /api/v1/reviews/due) — 오늘 것 + 기한 지난 것
  static Future<List<DueReview>> fetchDueReviews() async {
    final json = await ApiClient.get('/api/v1/reviews/due');
    final list = json['reviews'] as List? ?? const [];
    return [
      for (final item in list) DueReview.fromJson(item as Map<String, dynamic>),
    ];
  }

  // 복습 답 제출 (POST /api/v1/reviews/{id}/submit)
  static Future<QuizResult> submitReview(int reviewId, String answer) async {
    final json = await ApiClient.post(
      '/api/v1/reviews/$reviewId/submit',
      body: {'answer': answer},
    );
    return QuizResult.fromJson(json);
  }

  // 답 제출 (POST /api/v1/quizzes/{id}/submit)
  static Future<QuizResult> submit(int quizId, String answer) async {
    final json = await ApiClient.post(
      '/api/v1/quizzes/$quizId/submit',
      body: {'answer': answer},
    );
    return QuizResult.fromJson(json);
  }
}
