// 학습 통계 한 기간 (GET /api/v1/users/me/statistics 의 today / this_week / total)
class QuizStatPeriod {
  const QuizStatPeriod({
    this.attemptCount = 0,
    this.correctAttemptCount = 0,
    this.solvedQuizCount = 0,
    this.accuracyPercent = 0,
  });

  final int attemptCount; // 제출 횟수 (같은 문제 재도전 포함)
  final int correctAttemptCount; // 그중 정답
  final int solvedQuizCount; // 푼 문제 수 (재도전은 한 문제로)
  final double accuracyPercent; // 정답률 (%) = 정답 제출 / 전체 제출

  int get accuracy => accuracyPercent.round();

  factory QuizStatPeriod.fromJson(Object? json) {
    if (json is! Map) return const QuizStatPeriod();
    return QuizStatPeriod(
      attemptCount: json['attempt_count'] as int? ?? 0,
      correctAttemptCount: json['correct_attempt_count'] as int? ?? 0,
      solvedQuizCount: json['solved_quiz_count'] as int? ?? 0,
      accuracyPercent: (json['accuracy_percent'] as num? ?? 0).toDouble(),
    );
  }
}

// 오늘 / 이번 주(월요일부터) / 누적 통계
class QuizStatistics {
  const QuizStatistics({
    this.today = const QuizStatPeriod(),
    this.thisWeek = const QuizStatPeriod(),
    this.total = const QuizStatPeriod(),
  });

  final QuizStatPeriod today;
  final QuizStatPeriod thisWeek;
  final QuizStatPeriod total;

  factory QuizStatistics.fromJson(Map<String, dynamic> json) => QuizStatistics(
    today: QuizStatPeriod.fromJson(json['today']),
    thisWeek: QuizStatPeriod.fromJson(json['this_week']),
    total: QuizStatPeriod.fromJson(json['total']),
  );
}
