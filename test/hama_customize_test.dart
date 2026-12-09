import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_hama/models/hama_item.dart';
import 'package:smart_hama/screens/shop/hama_customize_view.dart';
import 'package:smart_hama/services/user_service.dart';
import 'package:smart_hama/widgets/hama_item_art.dart';

void main() {
  HamaItem item(
    int id,
    String name,
    String slot,
    int price, {
    bool owned = false,
  }) => HamaItem.fromJson({
    'id': id,
    'name': name,
    'price': price,
    'image_url': 'https://placehold.co/256x256.png',
    'is_owned': owned,
    'equip_slot': slot,
  })!;

  test('슬롯을 모르는 상품은 빼요', () {
    expect(
      HamaItem.fromJson({'id': 1, 'name': '이상한 것', 'equip_slot': 'shoes'}),
      isNull,
    );
    expect(item(1, '왕관', 'hat', 30).slot, HamaSlot.hat);
  });

  test('이름으로 피그마 그림을 찾아요', () {
    expect(
      HamaItemLook.of(item(1, '둥근 안경', 'glasses', 10))?.hama,
      'assets/images/hama_custom_round_glasses.png',
    );
    expect(
      HamaItemLook.of(item(2, '노란 스카프', 'neck', 20))?.art,
      'assets/icons/item_scarf.svg',
    );
    expect(HamaItemLook.of(item(3, '[테스트] 안경', 'glasses', 30)), isNull);
  });

  Future<void> pumpView(WidgetTester tester, {required int coin}) async {
    tester.view.physicalSize = const Size(390, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    UserService.coin.value = coin;
    addTearDown(() => UserService.coin.value = null);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HamaCustomizeView(
            header: const SizedBox.shrink(),
            initialItems: [
              item(1, '마술사 모자', 'hat', 10),
              item(2, '밀짚모자', 'hat', 20, owned: true),
              item(3, '둥근 안경', 'glasses', 10),
              item(4, '노란 티셔츠', 'outfit', 15),
            ],
          ),
        ),
      ),
    );
  }

  testWidgets('안 가진 아이템을 누르면 입어 보고 구매 버튼이 떠요', (tester) async {
    await pumpView(tester, coin: 30);

    // 모자 탭이 먼저 보여요
    expect(find.text('마술사 모자'), findsOneWidget);
    expect(find.text('10코인'), findsOneWidget);
    expect(find.text('보유 중'), findsOneWidget);
    expect(find.text('둥근 안경'), findsNothing);

    await tester.tap(find.text('마술사 모자'));
    await tester.pump();
    expect(find.text('입어 보는 중'), findsOneWidget);
    expect(find.text('구매하기'), findsOneWidget);
    expect(find.text('구매 후 남는 코인'), findsOneWidget);
    expect(find.text('20'), findsOneWidget);

    // 가진 모자로 바꾸면 "착용하기" 버튼
    await tester.tap(find.text('밀짚모자'));
    await tester.pump();
    expect(find.text('구매하기'), findsNothing);
    expect(find.text('착용하기'), findsOneWidget);

    // 모두 벗기기
    await tester.tap(find.bySemanticsLabel('모두 벗기기'));
    await tester.pump();
    expect(find.text('착용하기'), findsNothing);

    // 배경 탭엔 기본 배경이 늘 있어요
    await tester.tap(find.bySemanticsLabel('배경'));
    await tester.pump();
    expect(find.text('기본'), findsOneWidget);
    expect(find.text('착용 중'), findsOneWidget);
  });

  testWidgets('코인이 모자라면 마이너스 대신 안내만 보이고 구매 버튼이 막혀요', (tester) async {
    await pumpView(tester, coin: 5);

    await tester.tap(find.text('마술사 모자'));
    await tester.pump();
    expect(find.text('구매하기'), findsOneWidget);
    expect(find.text('코인이 부족해요'), findsOneWidget);
    expect(find.text('구매 후 남는 코인'), findsNothing);
    expect(find.text('-5'), findsNothing);

    // 눌러도 구매 팝업이 안 떠요
    await tester.tap(find.text('구매하기'));
    await tester.pump();
    expect(find.byType(Dialog), findsNothing);
  });

  testWidgets('옷 세트 탭: 기본 흰 티셔츠와 판매 중인 옷', (tester) async {
    await pumpView(tester, coin: 30);

    await tester.tap(find.bySemanticsLabel('옷 세트'));
    await tester.pumpAndSettle();
    expect(find.text('흰 티셔츠'), findsOneWidget);
    expect(find.text('노란 티셔츠'), findsOneWidget);
    expect(find.text('15코인'), findsOneWidget);
  });
}
