import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_hama/screens/quiz/widgets/exit_block_dialog.dart';
import 'package:smart_hama/screens/shop/sticker_storage_screen.dart';
import 'package:smart_hama/screens/shop/widgets/purchase_done_dialog.dart';

void main() {
  Future<void> phone(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  // 버튼 하나로 팝업을 띄우는 화면
  Widget opener(Future<void> Function(BuildContext) open) => MaterialApp(
    home: Builder(
      builder: (context) => Scaffold(
        body: TextButton(
          onPressed: () => open(context),
          child: const Text('열기'),
        ),
      ),
    ),
  );

  testWidgets('퀴즈 나가기 막기 팝업: 문구, 계속 풀기로 닫힘', (tester) async {
    await phone(tester);
    await tester.pumpWidget(opener(showExitBlockDialog));
    await tester.tap(find.text('열기'));
    await tester.pumpAndSettle();

    expect(find.text('잠깐만요!'), findsOneWidget);
    expect(find.text('문제를 풀어야\n나갈 수 있어요'), findsOneWidget);
    expect(
      find.text('오늘의 퀴즈를 끝까지 풀어야 해요.\n답을 고르고 제출하면 나갈 수 있어요.'),
      findsOneWidget,
    );

    await tester.tap(find.text('계속 풀기'));
    await tester.pumpAndSettle();
    expect(find.text('잠깐만요!'), findsNothing);
  });

  testWidgets('스티커 구매 완료 팝업: 이름·남은 코인, 보관함 보기면 true', (tester) async {
    await phone(tester);
    bool? result;
    await tester.pumpWidget(
      opener((context) async {
        result = await showPurchaseDoneDialog(
          context,
          name: '쿠키먹는 하마',
          imageUrl: '',
          coinLeft: 109,
        );
      }),
    );
    await tester.tap(find.text('열기'));
    await tester.pumpAndSettle();

    expect(find.text('✓ 구매 완료'), findsOneWidget);
    expect(find.text('쿠키먹는 하마 스티커를\n보관함에 넣었어요!'), findsOneWidget);
    expect(find.text('남은 코인'), findsOneWidget);
    expect(find.text('109'), findsOneWidget);
    expect(find.text('확인'), findsOneWidget);

    await tester.tap(find.text('보관함 보기'));
    await tester.pumpAndSettle();
    expect(result, isTrue);
  });

  testWidgets('스티커 보관함 비어 있음: 하마 그림·안내, 정렬 칩 없음, 스티커 사러 가기', (tester) async {
    await phone(tester);
    await tester.pumpWidget(
      const MaterialApp(home: StickerStorageScreen(initialStickers: [])),
    );

    expect(find.text('0종 · 0장'), findsOneWidget);
    expect(find.text('첫 스티커를 모아 보세요'), findsOneWidget);
    expect(find.text('아직 모은 스티커가 없어요'), findsOneWidget);
    expect(
      find.text('샵에서 마음에 드는 하마 스티커를 골라 보세요.\n같은 스티커도 여러 장 모을 수 있어요.'),
      findsOneWidget,
    );
    expect(find.text('스티커 사러 가기'), findsOneWidget);
    expect(find.text('최근 획득순'), findsNothing);
    expect(find.text('샵에서 스티커 더 보기'), findsNothing);
  });
}
