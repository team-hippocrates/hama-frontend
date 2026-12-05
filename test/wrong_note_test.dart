import 'package:flutter_test/flutter_test.dart';
import 'package:smart_hama/models/quiz.dart';
import 'package:smart_hama/models/wrong_note.dart';
import 'package:smart_hama/services/wrong_note_service.dart';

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

  test('같은 문제를 또 틀리면 내 답은 새것, 분야는 남아요', () {
    var list = WrongNoteService.upsert(const [], note(1, cat: '역사'));
    list = WrongNoteService.upsert(list, note(1, answer: 'B', day: 3));
    expect(list, hasLength(1));
    expect(list.single.myAnswer, 'B');
    expect(list.single.categoryName, '역사');
    expect(list.single.wrongAt, DateTime(2026, 12, 3));
  });

  test('저장했다 다시 읽어도 같아요', () {
    final n = WrongNote.fromJson(note(7, cat: '과학').toJson());
    expect(n.quizId, 7);
    expect(n.categoryName, '과학');
    expect(WrongNote.fromJson(note(8).toJson()).categoryName, isNull);
  });
}
