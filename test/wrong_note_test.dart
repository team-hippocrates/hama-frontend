import 'package:flutter_test/flutter_test.dart';
import 'package:smart_hama/models/quiz.dart';
import 'package:smart_hama/models/wrong_note.dart';

WrongNote note(int id, {String? cat, String answer = 'A', int day = 1}) =>
    WrongNote(
      quizId: id,
      question: '문제 $id',
      myAnswer: answer,
      wrongAt: DateTime(2026, 12, day),
      categoryName: cat,
    );

DueReview review(int quizId, {required int reviewDay, required DateTime due}) =>
    DueReview(
      reviewId: quizId * 10,
      reviewDay: reviewDay,
      dueDate: due,
      quiz: Quiz(
        id: quizId,
        type: 'ox',
        question: '문제 $quizId',
        options: const [],
      ),
    );

void main() {
  final today = DateTime(2026, 12, 5);

  test('복습 주기 0·3·7·14·30일 → 1~5단계', () {
    expect(WrongNoteEntry.stageOf(0), 1);
    expect(WrongNoteEntry.stageOf(3), 2);
    expect(WrongNoteEntry.stageOf(30), 5);
    expect(WrongNoteEntry.stageOf(5), 2);
  });

  test('복습할 날이 된 오답이 먼저, 오래 밀린 것부터', () {
    final entries = WrongNoteEntry.build(
      [note(1, day: 4), note(2, day: 1), note(3, day: 3)],
      [
        review(2, reviewDay: 0, due: DateTime(2026, 12, 5)),
        review(3, reviewDay: 3, due: DateTime(2026, 12, 3)),
      ],
      today,
    );
    expect(entries.map((e) => e.note.quizId), [3, 2, 1]);
    expect(entries[0].dueLabel(today), '2일 지남');
    expect(entries[0].stage, 2);
    expect(entries[1].dueLabel(today), '오늘');
    expect(entries[2].dueLabel(today), isNull);
    expect(entries[2].stage, isNull);
  });

  test('서버 오답: 객관식 내 답은 보기 내용, 분야·다음 복습 날짜', () {
    final n = WrongNote.fromJson({
      'quiz': {
        'id': 7,
        'type': 'multiple_choice',
        'question': '조선 최초의 한글 소설은?',
        'category_name': '역사',
        'difficulty': 'easy',
        'options': [
          {'option_key': 'A', 'content': '홍길동전'},
          {'option_key': 'B', 'content': '구운몽'},
        ],
      },
      'selected_answer': 'B',
      'submitted_at': '2026-12-04T10:00:00Z',
      'review_day': 3,
      'next_review_date': '2026-12-08',
      'status': 'completed',
    });
    expect(n.quizId, 7);
    expect(n.myAnswer, '구운몽');
    expect(n.categoryName, '역사');
    expect(n.nextReviewDate, DateTime(2026, 12, 8));

    final entry = WrongNoteEntry(note: n);
    expect(entry.stage, 2);
    expect(entry.dueLabel(DateTime(2026, 12, 7)), '내일');
    expect(entry.dueLabel(DateTime(2026, 12, 5)), '3일 후');
  });

  test('남은 복습이 없으면 단계·날짜 없음, OX 답은 O/X', () {
    final n = WrongNote.fromJson({
      'quiz': {'id': 8, 'type': 'ox', 'question': '물은 100도에서 끓는다'},
      'selected_answer': 'x',
      'submitted_at': '2026-12-04T10:00:00Z',
      'review_day': null,
      'next_review_date': null,
    });
    expect(n.myAnswer, 'X');
    final entry = WrongNoteEntry(note: n);
    expect(entry.stage, isNull);
    expect(entry.dueLabel(DateTime(2026, 12, 7)), isNull);
  });
}
