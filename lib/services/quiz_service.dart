import '../models/quiz.dart';
import '../models/quiz_options.dart';
import 'api_client.dart';

class QuizService {
  QuizService._();

  // 다음 문제 받기 (GET /api/v1/quizzes/next?type=ox|multiple_choice)
  static Future<Quiz> fetchNext(QuizType type) async {
    final apiType = type.apiValue;
    if (apiType == null) {
      throw ApiException('${type.title}은 아직 준비 중이에요.');
    }
    try {
      return await _fetch(apiType);
    } on ApiException catch (e) {
      // 409: 다른 유형의 퀴즈를 풀던 중이면 그 문제를 먼저 이어서 풀어요
      final detail = e.detail;
      if (e.statusCode == 409 &&
          detail is Map &&
          detail['active_quiz_type'] is String) {
        return _fetch(detail['active_quiz_type'] as String);
      }
      rethrow;
    }
  }

  static Future<Quiz> _fetch(String apiType) async {
    final json = await ApiClient.get(
      '/api/v1/quizzes/next',
      query: {'type': apiType},
    );
    return Quiz.fromJson(json);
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
