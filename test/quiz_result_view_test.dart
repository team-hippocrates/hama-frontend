import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_hama/screens/quiz/widgets/quiz_result_view.dart';

Widget _view({required bool correct, required String explanation}) =>
    MaterialApp(
      home: Scaffold(
        body: QuizResultView(
          isCorrect: correct,
          question: '훈민정음이 반포된 해는?',
          myAnswer: 'B. 1446년',
          correctAnswer: 'B. 1446년',
          explanation: explanation,
          earnedCoins: 10,
          notice: '이 문제는 3일 뒤 다시 나와요',
          onExit: () {},
          onNext: () {},
          onRetry: () {},
        ),
      ),
    );

void main() {
  for (final height in [844.0, 730.0]) {
    for (final correct in [true, false]) {
      testWidgets(
        '결과 화면 ${correct ? '정답' : '오답'} 높이 $height: 짧으면 한 화면, 길면 전체 스크롤',
        (tester) async {
          tester.view.physicalSize = Size(390, height);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);

          // 짧은 해설: 스크롤할 게 없어요
          await tester.pumpWidget(
            _view(correct: correct, explanation: '세종대왕이 1446년에 반포했어요.'),
          );
          expect(tester.takeException(), isNull);
          final scroll = tester.state<ScrollableState>(find.byType(Scrollable));
          expect(scroll.position.maxScrollExtent, 0);

          expect(
            tester.getRect(find.text('나가기')).bottom,
            lessThanOrEqualTo(height),
          );

          // 긴 해설: 화면 전체가 스크롤
          await tester.pumpWidget(
            _view(correct: correct, explanation: '아주 긴 해설이에요. ' * 80),
          );
          expect(tester.takeException(), isNull);
          final long = tester.state<ScrollableState>(find.byType(Scrollable));
          expect(long.position.maxScrollExtent, greaterThan(0));
        },
      );
    }
  }

  for (final correct in [true, false]) {
    testWidgets(
      '결과 화면 ${correct ? '정답' : '오답'}: 조금 넘치는 해설은 하마·여백을 줄여 한 화면에',
      (tester) async {
        tester.view.physicalSize = const Size(390, 730);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          _view(correct: correct, explanation: '세종대왕이 1446년에 반포했어요. ' * 4),
        );
        await tester.pump(); // 그려 본 뒤 더 줄여서 다시 그려요
        expect(tester.takeException(), isNull);
        final scroll = tester.state<ScrollableState>(find.byType(Scrollable));
        expect(scroll.position.maxScrollExtent, 0);
        expect(
          tester.getRect(find.text('나가기')).bottom,
          lessThanOrEqualTo(730),
        );
      },
    );
  }
}
