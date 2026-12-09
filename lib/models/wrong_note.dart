import 'quiz.dart';

// 오답 노트의 틀린 문제 하나 (GET /api/v1/quizzes/incorrect 의 items[])
class WrongNote {
  const WrongNote({
    required this.quizId,
    required this.question,
    required this.myAnswer,
    required this.wrongAt,
    this.categoryName,
    this.reviewDay,
    this.nextReviewDate,
  });

  final int quizId;
  final String question;
  final String myAnswer; // 화면에 보일 내 답 (객관식은 보기 내용, OX는 "O"/"X")
  final DateTime wrongAt; // 마지막으로 틀린 때
  final String? categoryName; // "역사"
  final int? reviewDay; // 다음 복습 주기 (0·3·7·14·30), 남은 복습이 없으면 null
  final DateTime? nextReviewDate; // 다음 복습 날 (날짜만)

  factory WrongNote.fromJson(Map<String, dynamic> json) {
    final quiz = Quiz.fromJson(json['quiz'] as Map<String, dynamic>);
    final next = DateTime.tryParse('${json['next_review_date']}');
    return WrongNote(
      quizId: quiz.id,
      question: quiz.question,
      myAnswer: answerText(quiz, '${json['selected_answer'] ?? '-'}'),
      wrongAt:
          DateTime.tryParse('${json['submitted_at']}')?.toLocal() ??
          DateTime.now(),
      categoryName: quiz.categoryName,
      reviewDay: json['review_day'] as int?,
      nextReviewDate: next == null
          ? null
          : DateTime(next.year, next.month, next.day),
    );
  }

  // 서버가 준 답(key)을 화면 글자로: 객관식은 보기 내용, OX는 O/X
  static String answerText(Quiz quiz, String key) {
    if (quiz.isOx) return key.toUpperCase();
    for (final c in quiz.options) {
      if (c.key.toUpperCase() == key.toUpperCase()) return c.content;
    }
    return key;
  }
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

  int? get stage {
    final day = review?.reviewDay ?? note.reviewDay;
    return day == null ? null : stageOf(day);
  }

  // "2일 지남" / "오늘" / "내일" / "3일 후" (남은 복습이 없으면 null)
  String? dueLabel(DateTime today) {
    final r = review;
    if (r != null) {
      final days = r.daysOverdue(today);
      return days > 0 ? '$days일 지남' : '오늘';
    }
    final next = note.nextReviewDate;
    if (next == null) return null;
    final days = next
        .difference(DateTime(today.year, today.month, today.day))
        .inDays;
    if (days <= 0) return '오늘';
    return days == 1 ? '내일' : '$days일 후';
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
