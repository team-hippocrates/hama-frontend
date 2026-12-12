import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:smart_hama/models/quiz.dart';
import 'package:smart_hama/screens/quiz/quiz_play_screen.dart';
import 'package:smart_hama/services/api_client.dart';

const _quiz = Quiz(
  id: 1,
  type: 'multiple_choice',
  question: '훈민정음이 반포된 해는?',
  categoryName: '역사',
  options: [
    QuizChoice(key: 'A', content: '1443년'),
    QuizChoice(key: 'B', content: '1446년'),
  ],
);

void main() {
  setUp(() {
    ApiClient.tokenProvider = () async => 'token';
    ApiClient.tokenRefresher = () async => null;
  });

  Future<void> open(WidgetTester tester, {required bool correct}) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    ApiClient.client = MockClient(
      (_) async => http.Response(
        jsonEncode({
          'is_correct': correct,
          'explanation': '세종대왕이 1446년에 반포했어요.',
          'message': '해설을 확인하고 다시 풀어보세요.',
        }),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<bool>(
                builder: (_) =>
                    const QuizPlayScreen.review(quiz: _quiz, reviewId: 7),
              ),
            ),
            child: const Text('열기'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('열기'));
    await tester.pumpAndSettle();
  }

  Future<void> answer(WidgetTester tester) async {
    await tester.tap(find.text('1443년'));
    await tester.pump();
    await tester.tap(find.text('제출하기'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('복습: 풀기 전에는 뒤로 가기로 나갈 수 있어요', (tester) async {
    await open(tester, correct: false);
    final nav = tester.state<NavigatorState>(find.byType(Navigator));
    nav.maybePop();
    await tester.pumpAndSettle();
    expect(find.text('열기'), findsOneWidget);
  });

  testWidgets('복습: 틀리면 맞힐 때까지 나가기 막기 팝업이 떠요', (tester) async {
    await open(tester, correct: false);
    await answer(tester);
    expect(find.text('땡! 아쉬워요'), findsOneWidget);

    await tester.tap(find.text('나가기'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('잠깐만요!'), findsOneWidget);

    // 다시 풀기 화면에서 뒤로 가기도 막혀요
    await tester.tap(find.text('계속 풀기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('다시 풀어보기'));
    await tester.pumpAndSettle();
    final nav = tester.state<NavigatorState>(find.byType(Navigator));
    nav.maybePop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('잠깐만요!'), findsOneWidget);
  });
}
