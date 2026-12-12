import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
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
      testWidgets('문제 화면 $type 높이 $height: 짧으면 한 화면, 길면 전체 스크롤', (
        tester,
      ) async {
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
          return tester.state<ScrollableState>(find.byType(Scrollable));
        }

        // 짧은 문제: 스크롤 없음
        expect((await show('훈민정음이 반포된 해는?')).position.maxScrollExtent, 0);
        expect(
          tester.getRect(find.text('제출하기')).bottom,
          lessThanOrEqualTo(height),
        );
        // 긴 문제: 화면 전체가 스크롤 (제출 버튼은 맨 아래로 내려가요)
        expect(
          (await show('아주 긴 문제예요. ' * 60)).position.maxScrollExtent,
          greaterThan(0),
        );
      });
    }
  }

  testWidgets('웹 폰 틀(852)에서 조금 긴 문제는 간격을 줄여 스크롤 없이 한 화면', (tester) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const question =
        '다음 자료에서 설명하는 왕의 업적으로 옳은 것은?\n\n'
        "왕은 억울하게 노비가 된 사람들을 양인으로 해방시키는 '노비안검법'을 실시하였고, "
        "'과거제'를 도입하였다.";
    await tester.pumpWidget(
      MaterialApp(
        home: QuizPlayScreen(
          quiz: Quiz(
            id: 1,
            type: 'multiple_choice',
            question: question,
            categoryName: '역사',
            options: const [
              QuizChoice(key: 'A', content: '전국의 주요 거점인 12목에 처음으로 지방관을 파견하였다.'),
              QuizChoice(key: 'B', content: '유교 경전의 이해도를 평가하는 독서삼품과를 설치하였다.'),
              QuizChoice(key: 'C', content: '광덕, 준풍과 같은 독자적인 연호를 제정하여 사용하였다.'),
              QuizChoice(
                key: 'D',
                content: '후대 왕들이 지켜야 할 통치 규범으로 훈요 10조를 남겼다.',
              ),
            ],
          ),
          difficulty: QuizDifficulty.normal,
        ),
      ),
    );
    // 그려 본 뒤 넘치면 줄여서 다시 그려요
    for (var i = 0; i < 4; i++) {
      await tester.pump();
    }
    expect(tester.takeException(), isNull);
    final scroll = tester.state<ScrollableState>(find.byType(Scrollable));
    expect(scroll.position.maxScrollExtent, 0);
    expect(tester.getRect(find.text('제출하기')).bottom, lessThanOrEqualTo(852));
    // 피그마 간격(위 66) 그대로였으면 넘쳤을 문제라 간격이 줄어 있어요
    expect(tester.getRect(find.byType(SvgPicture).first).top, lessThan(66));
  });
}
