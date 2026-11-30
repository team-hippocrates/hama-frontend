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
