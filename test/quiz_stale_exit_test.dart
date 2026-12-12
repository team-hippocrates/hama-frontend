import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:smart_hama/models/quiz.dart';
import 'package:smart_hama/models/quiz_options.dart';
import 'package:smart_hama/screens/quiz/quiz_play_screen.dart';
import 'package:smart_hama/services/api_client.dart';

const _quiz = Quiz(
  id: 11,
  type: 'multiple_choice',
  question: '훈민정음이 반포된 해는?',
  categoryName: '역사',
  options: [
    QuizChoice(key: 'A', content: '1443년'),
    QuizChoice(key: 'B', content: '1446년'),
  ],
);

http.Response _json(Object body, int status) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

void main() {
  late List<String> requests;
  late String staleMessage;
  late Map<String, dynamic>? activeQuiz;

  setUp(() {
    requests = [];
    staleMessage = '이미 완료한 퀴즈입니다.';
    activeQuiz = null;
    ApiClient.tokenProvider = () async => 'token';
    ApiClient.tokenRefresher = () async => null;
    ApiClient.client = MockClient((req) async {
      requests.add('${req.method} ${req.url.path}');
      if (req.url.path.endsWith('/submit')) {
        return _json({'detail': staleMessage}, 409);
      }
      if (req.url.path == '/api/v1/quizzes/active') {
        return _json({'quiz': activeQuiz}, 200);
      }
      return _json({}, 404);
    });
  });

  Future<void> start(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => playQuizzes(
                Navigator.of(context),
                _quiz,
                type: QuizType.multipleChoice,
                difficulty: QuizDifficulty.normal,
                from: '홈 이어서 풀기',
                messenger: ScaffoldMessenger.of(context),
              ),
              child: const Text('열기'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('열기'));
    await tester.pumpAndSettle();
  }

  Future<void> submit(WidgetTester tester) async {
    await tester.tap(find.text('1443년'));
    await tester.pump();
    await tester.tap(find.text('제출하기'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  for (final message in ['이미 완료한 퀴즈입니다.', '퀴즈 진행 상태가 변경되었습니다.']) {
    testWidgets('"$message" → 나가기가 열리고, 나가면 진행 문제를 서버에서 다시 받아요', (
      tester,
    ) async {
      staleMessage = message;
      await start(tester);
      await submit(tester);

      // 안내에 문제 ID·화면이 같이 보여요
      expect(find.textContaining('문제 ID 11 · 홈 이어서 풀기'), findsOneWidget);
      expect(find.text('나가기'), findsOneWidget);

      // 뒤로 가기도 막히지 않아요 (나가기 막기 팝업 없음)
      tester.state<NavigatorState>(find.byType(Navigator)).maybePop();
      await tester.pumpAndSettle();
      expect(find.text('잠깐만요!'), findsNothing);
      expect(find.text('열기'), findsOneWidget);
      expect(requests.last, 'GET /api/v1/quizzes/active');
    });
  }

  testWidgets('다시 받은 진행 문제가 있으면 그 문제를 이어서 보여줘요', (tester) async {
    activeQuiz = {
      'id': 12,
      'type': 'ox',
      'question': '고래는 포유류다',
      'options': [],
    };
    await start(tester);
    await submit(tester);
    await tester.tap(find.text('나가기'));
    await tester.pumpAndSettle();
    expect(find.text('고래는 포유류다'), findsOneWidget);
  });

  testWidgets('다른 오류는 지금처럼 나가기가 막혀요', (tester) async {
    staleMessage = '';
    ApiClient.client = MockClient((_) async => _json({'detail': '서버 오류'}, 500));
    await start(tester);
    await submit(tester);
    expect(find.text('제출하기'), findsOneWidget);
    tester.state<NavigatorState>(find.byType(Navigator)).maybePop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('잠깐만요!'), findsOneWidget);
  });
}
