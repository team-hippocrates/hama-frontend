import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/quiz_options.dart';
import 'auth_service.dart';

// 풀던 퀴즈 기록 (문제 유형 + 고른 난이도)
class ActiveQuiz {
  const ActiveQuiz({required this.type, required this.difficulty});

  final QuizType type;
  final QuizDifficulty difficulty;
}

// 지금 풀고 있는 퀴즈를 기기에 적어 두는 곳
// 앱을 껐다 켜거나 로그아웃 후 다시 로그인해도 풀던 문제로 바로 돌아가게 해요
// TODO(백엔드): "진행 중인 문제" 조회 API가 생기면 그걸로 바꾸기
//   (지금은 GET /quizzes/next 가 진행 중인 문제가 없으면 새 문제를 내줘서, 기기에 기록해 둬요)
class ActiveQuizStore {
  ActiveQuizStore._();

  // 사용자마다 따로 저장 (한 기기에서 여러 계정을 써도 섞이지 않게)
  static String? get _key {
    final userId = AuthService.currentUserId;
    return userId == null ? null : 'active_quiz_$userId';
  }

  static Future<void> save(QuizType type, QuizDifficulty difficulty) async {
    final key = _key;
    if (key == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      key,
      jsonEncode({'type': type.apiValue, 'difficulty': difficulty.name}),
    );
  }

  static Future<ActiveQuiz?> load() async {
    final key = _key;
    if (key == null) return null;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(key);
    if (raw == null) return null;
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      return ActiveQuiz(
        type: QuizType.values.firstWhere((t) => t.apiValue == json['type']),
        difficulty: QuizDifficulty.values.byName(json['difficulty'] as String),
      );
    } catch (_) {
      await prefs.remove(key); // 기록이 망가졌으면 지워요
      return null;
    }
  }

  static Future<void> clear() async {
    final key = _key;
    if (key == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(key);
  }
}
