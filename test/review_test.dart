import 'package:flutter_test/flutter_test.dart';
import 'package:smart_hama/models/quiz.dart';

void main() {
  test('복습 목록 한 줄을 읽어요', () {
    final r = DueReview.fromJson({
      'review_id': 12,
      'review_day': 3,
      'due_date': '2026-12-02',
      'quiz': {
        'id': 5,
        'category_id': 1,
        'type': 'multiple_choice',
        'question': '인플레이션의 뜻은?',
        'options': [
          {'option_key': 'A', 'content': '물가 상승'},
          {'option_key': 'B', 'content': '물가 하락'},
        ],
      },
    });
    expect(r.reviewId, 12);
    expect(r.quiz.id, 5);
    expect(r.quiz.options.first.key, 'A');
    expect(r.daysOverdue(DateTime(2026, 12, 4, 15)), 2);
    expect(r.daysOverdue(DateTime(2026, 12, 2, 9)), 0);
  });

  DueReview row(int id, int quizId, int day, String due) => DueReview.fromJson({
    'review_id': id,
    'review_day': day,
    'due_date': due,
    'quiz': {
      'id': quizId,
      'category_id': 1,
      'type': 'ox',
      'question': 'Q$quizId',
    },
  });

  test('같은 문제의 0일차·3일차가 같이 오면 한 번만, 3일차 날짜로 보여 줘요', () {
    final merged = DueReview.mergeSameQuiz([
      row(336, 86, 0, '2026-12-07'),
      row(273, 75, 3, '2026-12-08'),
      row(337, 86, 3, '2026-12-10'),
    ]);

    expect(merged.map((r) => r.reviewId), [336, 273]);
    expect(merged.first.laterReviewIds, [337]);
    expect(merged.first.reviewDay, 3);
    expect(merged.first.dueDate, DateTime(2026, 12, 10));
    expect(merged.last.laterReviewIds, isEmpty);
  });

  test('0일차(맞힌 당일)만 온 문제는 복습 목록에 안 나와요', () {
    final merged = DueReview.mergeSameQuiz([
      row(400, 90, 0, '2026-12-12'),
      row(401, 91, 7, '2026-12-12'),
    ]);
    expect(merged.map((r) => r.reviewId), [401]);
  });
}
