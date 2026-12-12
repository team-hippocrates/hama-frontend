import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:smart_hama/models/hama_item.dart';
import 'package:smart_hama/screens/shop/hama_customize_view.dart';
import 'package:smart_hama/services/api_client.dart';
import 'package:smart_hama/services/equipped_hama_service.dart';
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

  // 서버로 보낸 요청 ("PUT /api/v1/users/me/equipped-items/hat" 처럼)
  late List<String> requests;
  setUp(() {
    requests = [];
    ApiClient.tokenProvider = () async => 'token';
    ApiClient.tokenRefresher = () async => null;
    ApiClient.client = MockClient((req) async {
      requests.add('${req.method} ${req.url.path}');
      if (req.method == 'DELETE') return http.Response('', 204);
      final body = req.url.path.endsWith('/purchase')
          ? {'balance': 0, 'message': '구매했어요!'}
          : <String, Object>{};
      return http.Response(
        jsonEncode(body),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });
    EquippedHamaService.clear();
  });

  Future<void> pumpView(
    WidgetTester tester, {
    required int coin,
    Map<HamaSlot, int> equipped = const {},
  }) async {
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
              item(5, '노란 스카프', 'neck', 20, owned: true),
              item(6, '니트 조끼', 'outfit', 30, owned: true),
            ],
            initialEquipped: equipped,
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

    // 한 번 더 누르면 입어 보기를 그만둬요
    await tester.tap(find.text('마술사 모자'));
    await tester.pump();
    expect(find.text('구매하기'), findsNothing);
    expect(find.text('10코인'), findsOneWidget);
    expect(requests, isEmpty); // 입어 보기는 서버에 안 보내요

    // 배경 탭엔 기본 배경이 늘 있어요
    await tester.tap(find.bySemanticsLabel('배경'));
    await tester.pump();
    expect(find.text('기본'), findsOneWidget);
    expect(find.text('착용 중'), findsOneWidget);
  });

  testWidgets('가진 아이템은 누르면 바로 입고, 한 번 더 누르면 바로 벗어요 (홈 하마도 같이)', (tester) async {
    await pumpView(tester, coin: 30);
    await tester.tap(find.bySemanticsLabel('목 장식'));
    await tester.pump();
    expect(find.text('보유 중'), findsOneWidget);

    await tester.tap(find.text('노란 스카프'));
    await tester.pumpAndSettle();
    expect(requests, ['PUT /api/v1/users/me/equipped-items/neck']);
    expect(find.text('착용 중'), findsOneWidget);
    expect(find.text('노란 스카프를 입혔어요'), findsOneWidget);
    expect(EquippedHamaService.look.value, isNotNull);
    expect(find.text('착용하기'), findsNothing); // 따로 누를 버튼 없이 바로 저장

    await tester.tap(find.text('노란 스카프'));
    await tester.pumpAndSettle();
    expect(requests.last, 'DELETE /api/v1/users/me/equipped-items/neck');
    expect(find.text('보유 중'), findsOneWidget);
    expect(find.text('착용 중'), findsNothing);
    expect(find.text('노란 스카프를 벗었어요'), findsOneWidget);
    expect(EquippedHamaService.look.value, isNull); // 홈·마이페이지 하마도 벗어요
  });

  testWidgets('입고 있는 자리에서 안 가진 걸 입어 보다 그만두면 원래 입던 것으로', (tester) async {
    await pumpView(tester, coin: 30, equipped: {HamaSlot.hat: 2});
    expect(find.text('착용 중'), findsOneWidget); // 밀짚모자

    await tester.tap(find.text('마술사 모자'));
    await tester.pump();
    expect(find.text('입어 보는 중'), findsOneWidget);
    expect(find.text('구매하기'), findsOneWidget);

    await tester.tap(find.text('마술사 모자'));
    await tester.pump();
    expect(find.text('입어 보는 중'), findsNothing);
    expect(find.text('구매하기'), findsNothing);
    expect(find.text('착용 중'), findsOneWidget);
    expect(requests, isEmpty);
  });

  testWidgets('사면 바로 입고, 다시 누르면 벗어요', (tester) async {
    await pumpView(tester, coin: 30);
    await tester.tap(find.text('마술사 모자'));
    await tester.pump();
    await tester.tap(find.text('구매하기'));
    await tester.pumpAndSettle();
    // 구매 팝업의 "구매하기"
    await tester.tap(find.text('구매하기').last);
    await tester.pumpAndSettle();
    expect(requests, [
      'POST /api/v1/shop/items/1/purchase',
      'PUT /api/v1/users/me/equipped-items/hat',
    ]);
    expect(find.text('착용 중'), findsOneWidget);
    expect(EquippedHamaService.look.value, isNotNull);

    await tester.tap(find.text('마술사 모자'));
    await tester.pumpAndSettle();
    expect(requests.last, 'DELETE /api/v1/users/me/equipped-items/hat');
    expect(EquippedHamaService.look.value, isNull);
  });

  testWidgets('모두 벗기기·흰 티셔츠는 서버에서도 바로 벗어요', (tester) async {
    await pumpView(
      tester,
      coin: 30,
      equipped: {HamaSlot.outfit: 6, HamaSlot.neck: 5},
    );

    // 옷 세트 탭: 흰 티셔츠를 누르면 니트 조끼를 벗어요
    await tester.tap(find.bySemanticsLabel('옷 세트'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('흰 티셔츠'));
    await tester.pumpAndSettle();
    expect(requests, ['DELETE /api/v1/users/me/equipped-items/outfit']);
    expect(find.text('흰 티셔츠로 갈아입었어요'), findsOneWidget);

    // 모두 벗기기: 남은 목 장식도
    await tester.tap(find.bySemanticsLabel('모두 벗기기'));
    await tester.pumpAndSettle();
    expect(requests.last, 'DELETE /api/v1/users/me/equipped-items/neck');
    expect(EquippedHamaService.look.value, isNull);
  });

  test('홈 하마: 입은 것만, 벗은 건 빼고 겹쳐요', () {
    final items = [
      item(5, '노란 스카프', 'neck', 20, owned: true),
      item(6, '니트 조끼', 'outfit', 30, owned: true),
      item(7, '왕관', 'hat', 30, owned: true),
    ];
    expect(EquippedHamaService.pick(items, {}), isNull);
    final all = EquippedHamaService.pick(items, {
      HamaSlot.outfit: 6,
      HamaSlot.neck: 5,
      HamaSlot.hat: 7,
    })!;
    expect(all.layers.length, 2); // 스카프 + 왕관
    final noScarf = EquippedHamaService.pick(items, {
      HamaSlot.outfit: 6,
      HamaSlot.hat: 7,
    })!;
    expect(noScarf.image, all.image);
    expect(noScarf.layers.length, 1); // 왕관만
  });

  testWidgets('코인이 모자라면 빨간 안내와 퀴즈 풀고 코인 모으기 버튼', (tester) async {
    await pumpView(tester, coin: 5);

    await tester.tap(find.text('마술사 모자'));
    await tester.pump();
    // 피그마 1309:2713: "왕관을 사려면 코인이 18개 더 필요해요"
    expect(find.text('마술사 모자를 사려면 코인이 5개 더 필요해요'), findsOneWidget);
    expect(find.text('퀴즈 풀고 코인 모으기'), findsOneWidget);
    expect(find.text('구매하기'), findsNothing);
    expect(find.text('구매 후 남는 코인'), findsNothing);
  });

  testWidgets('옷 세트 탭: 기본 흰 티셔츠와 판매 중인 옷', (tester) async {
    await pumpView(tester, coin: 30);

    await tester.tap(find.bySemanticsLabel('옷 세트'));
    await tester.pumpAndSettle();
    expect(find.text('흰 티셔츠'), findsOneWidget);
    expect(find.text('노란 티셔츠'), findsOneWidget);
    expect(find.text('15코인'), findsOneWidget);

    // 옷 세트는 옷마다 입은 하마 그림이 있어요
    expect(
      HamaItemLook.of(item(4, '노란 티셔츠', 'outfit', 15))?.hama,
      'assets/images/hama_outfit_02.png',
    );
    expect(
      HamaItemLook.of(item(5, '데님 멜빵', 'outfit', 40))?.thumbImage,
      'assets/images/outfit_thumb_15.png',
    );
  });
}
