import 'package:flutter_test/flutter_test.dart';
import 'package:smart_hama/models/quiz_options.dart';
import 'package:smart_hama/services/quiz_service.dart';

void main() {
  test('남은 문제가 없을 때 안내 문구', () {
    expect(
      QuizService.noMoreQuizMessage(QuizType.multipleChoice),
      '객관식 문제를 모두 풀었어요! 새 문제가 곧 추가돼요',
    );
    expect(
      QuizService.noMoreQuizMessage(QuizType.ox),
      'OX 퀴즈 문제를 모두 풀었어요! 새 문제가 곧 추가돼요',
    );
  });
}
