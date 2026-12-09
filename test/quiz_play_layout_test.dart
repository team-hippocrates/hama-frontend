import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_hama/models/quiz.dart';
import 'package:smart_hama/models/quiz_options.dart';
import 'package:smart_hama/screens/quiz/quiz_play_screen.dart';

Quiz _quiz(String type, String question) => Quiz(
  id: 1,
  type: type,
  question: question,
  categoryName: '역사',
  options: type == 'ox'
      ? const []
      : const [
          QuizChoice(key: 'A', content: '1443년'),
          QuizChoice(key: 'B', content: '1446년'),
          QuizChoice(key: 'C', content: '1450년'),
          QuizChoice(key: 'D', content: '1418년'),
        ],
);

void main() {
  for (final height in [844.0, 730.0]) {
    for (final type in ['multiple_choice', 'ox']) {
      testWidgets('문제 화면 $type 높이 $height: 스크롤 없이 한 화면', (tester) async {
        tester.view.physicalSize = Size(390, height);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        Future<ScrollableState> show(String question) async {
          await tester.pumpWidget(
            MaterialApp(
              home: QuizPlayScreen(
                quiz: _quiz(type, question),
                difficulty: QuizDifficulty.normal,
              ),
            ),
          );
          expect(tester.takeException(), isNull);
          expect(
            tester.getRect(find.text('제출하기')).bottom,
            lessThanOrEqualTo(height),
          );
          return tester.state<ScrollableState>(find.byType(Scrollable));
        }

        // 짧은 문제: 스크롤 없음
        expect((await show('훈민정음이 반포된 해는?')).position.maxScrollExtent, 0);
        // 긴 문제: 문제 카드만 스크롤
        expect(
          (await show('아주 긴 문제예요. ' * 60)).position.maxScrollExtent,
          greaterThan(0),
        );
      });
    }
  }
}
