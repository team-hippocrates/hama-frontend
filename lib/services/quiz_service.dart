import '../models/quiz.dart';
import '../models/quiz_options.dart';
import 'api_client.dart';

class QuizService {
  QuizService._();

  static Future<List<({int id, String name})>> fetchCategories() async {
    final json = await ApiClient.get('/api/v1/quizzes/categories');
    return [
      for (final item in json['categories'] as List)
        (id: item['id'] as int, name: item['name'] as String),
    ];
  }

  static Future<Quiz?> fetchActive() async {
    final json = await ApiClient.get('/api/v1/quizzes/active');
    return json['quiz'] == null ? null : Quiz.fromJson(json);
  }

  static Future<Quiz> fetchNext(
    QuizType type, {
    QuizDifficulty? difficulty,
    int? categoryId,
  }) async {
    try {
      return await _fetch(
        type.apiValue,
        difficulty: difficulty,
        categoryId: categoryId,
      );
    } on ApiException catch (e) {
      // 409: 다른 유형의 퀴즈를 풀던 중이면 그 문제를 먼저 이어서 풀어요
      final detail = e.detail;
      if (categoryId == null &&
          e.statusCode == 409 &&
          detail is Map &&
          detail['active_quiz_type'] is String) {
        return _fetch(detail['active_quiz_type'] as String);
      }
      // 404: 이 유형은 남은 문제를 다 풀었어요 (서버는 이미 푼 문제를 다시 내지 않아요)
      if (e.statusCode == 404) {
        throw ApiException(
          categoryId == null
              ? noMoreQuizMessage(type)
              : '선택한 조건에 맞는 남은 문제가 없어요.',
          statusCode: 404,
          detail: e.detail,
        );
      }
      rethrow;
    }
  }

  static String noMoreQuizMessage(QuizType type) =>
      '${type.title} 문제를 모두 풀었어요! 새 문제가 곧 추가돼요';

  static Future<Quiz> _fetch(
    String apiType, {
    QuizDifficulty? difficulty,
    int? categoryId,
  }) async {
    final json = await ApiClient.get(
      '/api/v1/quizzes/next',
      query: {
        'type': apiType,
        if (difficulty != null) 'difficulty': difficulty.apiValue,
        if (categoryId != null) 'category_id': categoryId.toString(),
      },
    );
    return Quiz.fromJson(json);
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
