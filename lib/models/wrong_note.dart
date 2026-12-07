import 'quiz.dart';

// 오답 노트에 적어 둔 틀린 문제 하나
class WrongNote {
  const WrongNote({
    required this.quizId,
    required this.question,
    required this.myAnswer,
    required this.wrongAt,
    this.categoryName,
  });

  final int quizId;
  final String question;
  final String myAnswer; // 화면에 보일 내 답 (예: "B. 구운몽", "O · 맞아요")
  final DateTime wrongAt; // 마지막으로 틀린 때
  final String? categoryName; // "역사" (복습 문제는 서버가 분야 이름을 안 줘서 없을 수 있어요)

  // 같은 문제를 또 틀렸을 때: 내 답·시간은 새것으로, 분야는 있는 쪽으로
  WrongNote mergedWith(WrongNote newer) => WrongNote(
    quizId: quizId,
    question: newer.question.isNotEmpty ? newer.question : question,
    myAnswer: newer.myAnswer,
    wrongAt: newer.wrongAt,
    categoryName: newer.categoryName ?? categoryName,
  );

  Map<String, dynamic> toJson() => {
    'quiz_id': quizId,
    'question': question,
    'my_answer': myAnswer,
    'wrong_at': wrongAt.toIso8601String(),
    'category': ?categoryName,
  };

  factory WrongNote.fromJson(Map<String, dynamic> json) => WrongNote(
    quizId: json['quiz_id'] as int,
    question: json['question'] as String? ?? '',
    myAnswer: json['my_answer'] as String? ?? '-',
    wrongAt: DateTime.tryParse('${json['wrong_at']}') ?? DateTime.now(),
    categoryName: json['category'] as String?,
  );
}

// 오답 카드 한 장에 보여줄 것 (오답 + 오늘 복습할 문제면 그 복습 정보)
class WrongNoteEntry {
  const WrongNoteEntry({required this.note, this.review});

  final WrongNote note;
  final DueReview? review; // 오늘(또는 지난) 복습할 문제면 있어요

  bool get isDue => review != null;

  // 서버 복습 주기 0·3·7·14·30일 → 1~5단계
  static const reviewDays = [0, 3, 7, 14, 30];
  static int stageOf(int reviewDay) {
    final i = reviewDays.indexOf(reviewDay);
    if (i >= 0) return i + 1;
    // 목록에 없는 값이면 그보다 작은 주기 개수로
    return reviewDays.where((d) => d <= reviewDay).length.clamp(1, 5);
  }

  int? get stage => review == null ? null : stageOf(review!.reviewDay);

  // "2일 지남" / "오늘" (복습할 날이 아니면 null)
  String? dueLabel(DateTime today) {
    final r = review;
    if (r == null) return null;
    final days = r.daysOverdue(today);
    return days > 0 ? '$days일 지남' : '오늘';
  }

  // 오답 목록 + 오늘 복습할 문제 → 카드 목록
  // 복습할 날이 된 것 먼저 (오래 밀린 것부터), 나머지는 최근에 틀린 것부터
  static List<WrongNoteEntry> build(
    List<WrongNote> notes,
    List<DueReview> due,
    DateTime today,
  ) {
    final byQuiz = <int, DueReview>{};
    for (final r in due) {
      final old = byQuiz[r.quiz.id];
      if (old == null || r.dueDate.isBefore(old.dueDate)) byQuiz[r.quiz.id] = r;
    }
    final entries = [
      for (final n in notes) WrongNoteEntry(note: n, review: byQuiz[n.quizId]),
    ];
    entries.sort((a, b) {
      if (a.isDue != b.isDue) return a.isDue ? -1 : 1;
      if (a.isDue) {
        final c = b.review!.daysOverdue(today) - a.review!.daysOverdue(today);
        if (c != 0) return c;
      }
      return b.note.wrongAt.compareTo(a.note.wrongAt);
    });
    return entries;
  }
}
