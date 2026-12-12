import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_hama/screens/home/widgets/review_card.dart';

void main() {
  testWidgets('복습할 문제가 없으면 피그마 카드: 문구·오답 노트 보기', (tester) async {
    var opened = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(20),
            child: ReviewEmptyCard(onWrongNote: () => opened = true),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('✓ 복습 완료'), findsOneWidget);
    expect(find.text('복습할 문제가 없어요'), findsOneWidget);
    expect(find.text('틀린 문제가 생기면\n여기에서 다시 알려드릴게요'), findsOneWidget);
    expect(find.text('Z z'), findsOneWidget);
    expect(tester.getSize(find.byType(ReviewEmptyCard)).height, 183);

    await tester.tap(find.text('오답 노트 보기'));
    expect(opened, isTrue);
  });
}
