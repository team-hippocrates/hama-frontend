import 'quiz_options.dart';

// 서버에서 받은 퀴즈 한 문제
class Quiz {
  const Quiz({
    required this.id,
    required this.type,
    required this.question,
    required this.options,
    this.categoryName,
    this.categoryId,
    this.difficulty,
  });

  final int id;
  final String type; // "ox" 또는 "multiple_choice"
  final String question;
  final List<QuizChoice> options; // 객관식 보기 (OX면 비어 있을 수 있어요)
  final String? categoryName;
  final int? categoryId;
  final QuizDifficulty? difficulty; // 서버 easy/medium/hard

  bool get isOx => type == 'ox';

  factory Quiz.fromJson(Map<String, dynamic> json) {
    // 응답이 {"quiz": {...}} 로 한 번 감싸져 와도 읽을 수 있게
    final data = json['quiz'] is Map<String, dynamic>
        ? json['quiz'] as Map<String, dynamic>
        : json;

    final rawOptions = data['options'] as List? ?? const [];
    final category = data['category'];

    return Quiz(
      id: (data['id'] ?? data['quiz_id']) as int,
      type: data['type'] as String? ?? 'ox',
      question: data['question'] as String? ?? '',
      options: [
        for (var i = 0; i < rawOptions.length; i++)
          QuizChoice.fromJson(rawOptions[i], i),
      ],
      categoryId: data['category_id'] as int?,
      categoryName: category is Map
          ? category['name'] as String?
          : (data['category_name'] as String?),
      difficulty: QuizDifficulty.fromApi(data['difficulty'] as String?),
    );
  }
}

// 객관식 보기 하나
class QuizChoice {
  const QuizChoice({required this.key, required this.content});

  final String key; // 서버에 보낼 답 (예: "1", "A")
  final String content; // 화면에 보일 글자

  factory QuizChoice.fromJson(dynamic json, int index) {
    if (json is Map) {
      return QuizChoice(
        key: '${json['option_key'] ?? json['key'] ?? index + 1}',
        content: '${json['content'] ?? json['text'] ?? ''}',
      );
    }
    // 보기가 그냥 글자 목록으로 오는 경우
    return QuizChoice(key: '${index + 1}', content: '$json');
  }
}

// 답 제출 결과
class QuizResult {
  const QuizResult({
    required this.isCorrect,
    this.correctAnswer,
    this.explanation,
    this.message,
    this.earnedCoins = 0,
  });

  final bool isCorrect;
  final String? correctAnswer;
  final String? explanation;
  final String? message;
  final int earnedCoins;

  factory QuizResult.fromJson(Map<String, dynamic> json) {
    return QuizResult(
      isCorrect: json['is_correct'] as bool? ?? false,
      correctAnswer: json['correct_answer']?.toString(),
      explanation: json['explanation'] as String?,
      message: json['message'] as String?,
      earnedCoins: json['earned_coins'] as int? ?? 0,
    );
  }
}

// 복습할 문제 하나 (GET /api/v1/reviews/due 의 reviews[])
class DueReview {
  const DueReview({
    required this.reviewId,
    required this.reviewDay,
    required this.dueDate,
    required this.quiz,
    this.laterReviewIds = const [],
  });

  final int reviewId;
  final int reviewDay; // 처음 맞힌 날로부터 며칠째 복습인지 (0, 3, 7, 14, 30)
  final DateTime dueDate; // 복습할 날 (날짜만)
  final Quiz quiz;
  // 같은 문제의 다음 차례 복습도 이미 날이 됐으면 그 id 들 (0일차를 미뤄서 3일차까지 같이 온 경우)
  // 한 번 맞히면 같이 끝내요 → 같은 문제가 두 번 나오지 않아요
  final List<int> laterReviewIds;

  // 같은 문제는 가장 앞 차례 하나만 남기고, 나머지 id 는 laterReviewIds 로 묶어요 (순서는 그대로)
  static List<DueReview> mergeSameQuiz(List<DueReview> reviews) {
    final first = <int, DueReview>{};
    final later = <int, List<int>>{};
    for (final r in reviews) {
      final old = first[r.quiz.id];
      if (old == null) {
        first[r.quiz.id] = r;
      } else if (r.reviewDay < old.reviewDay) {
        first[r.quiz.id] = r;
        later[r.quiz.id] = [...?later[r.quiz.id], old.reviewId];
      } else {
        later[r.quiz.id] = [...?later[r.quiz.id], r.reviewId];
      }
    }
    final seen = <int>{};
    return [
      for (final r in reviews)
        if (seen.add(r.quiz.id))
          first[r.quiz.id]!._withLater(later[r.quiz.id] ?? const []),
    ];
  }

  DueReview _withLater(List<int> ids) => DueReview(
    reviewId: reviewId,
    reviewDay: reviewDay,
    dueDate: dueDate,
    quiz: quiz,
    laterReviewIds: ids,
  );

  // 오늘 기준 며칠 지났는지 (0이면 오늘, 양수면 기한 지남)
  int daysOverdue(DateTime today) =>
      DateTime(today.year, today.month, today.day).difference(dueDate).inDays;

  factory DueReview.fromJson(Map<String, dynamic> json) {
    final due = DateTime.tryParse('${json['due_date']}') ?? DateTime.now();
    return DueReview(
      reviewId: json['review_id'] as int,
      reviewDay: json['review_day'] as int? ?? 0,
      dueDate: DateTime(due.year, due.month, due.day),
      quiz: Quiz.fromJson(json['quiz'] as Map<String, dynamic>),
    );
  }
}
