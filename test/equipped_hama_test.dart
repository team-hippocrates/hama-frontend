import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_hama/models/hama_item.dart';
import 'package:smart_hama/services/equipped_hama_service.dart';
import 'package:smart_hama/widgets/equipped_hama.dart';

HamaItem item(int id, String name, HamaSlot slot) => HamaItem(
  id: id,
  name: name,
  price: 10,
  imageUrl: '',
  isOwned: true,
  slot: slot,
);

void main() {
  final items = [
    item(1, '왕관', HamaSlot.hat),
    item(2, '선글라스', HamaSlot.glasses),
    item(3, '별 티셔츠', HamaSlot.outfit),
    item(4, '밤하늘', HamaSlot.background),
  ];

  test('아무것도 안 입었거나 배경만 있으면 기본 하마', () {
    expect(EquippedHamaService.pick(items, {}), isNull);
    expect(EquippedHamaService.pick(items, {HamaSlot.background: 4}), isNull);
  });

  test('마지막에 입힌 자리 그림을 보여 줘요', () {
    final equipped = {HamaSlot.hat: 1, HamaSlot.outfit: 3};
    expect(
      EquippedHamaService.pick(items, equipped, last: HamaSlot.outfit),
      'assets/images/hama_outfit_05.png',
    );
    expect(
      EquippedHamaService.pick(items, equipped, last: HamaSlot.hat),
      'assets/images/hama_custom_crown.png',
    );
  });

  test('마지막 자리를 모르면 모자 · 안경 · 목 장식 · 옷 세트 순서', () {
    expect(
      EquippedHamaService.pick(items, {
        HamaSlot.glasses: 2,
        HamaSlot.outfit: 3,
      }),
      'assets/images/hama_custom_sunglasses.png',
    );
    expect(
      EquippedHamaService.pick(items, {HamaSlot.outfit: 3}),
      'assets/images/hama_outfit_05.png',
    );
  });

  testWidgets('사거나 입히면 홈·마이페이지 하마 그림이 바로 바뀌어요', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      const MaterialApp(home: EquippedHama(width: 96, height: 117)),
    );
    Image image() => tester.widget<Image>(find.byType(Image));
    expect((image().image as AssetImage).assetName, EquippedHama.basic);

    await tester.runAsync(
      () => EquippedHamaService.update(items, {
        HamaSlot.hat: 1,
      }, last: HamaSlot.hat),
    );
    await tester.pump();
    expect(
      (image().image as AssetImage).assetName,
      'assets/images/hama_custom_crown.png',
    );

    await tester.runAsync(EquippedHamaService.clear);
    await tester.pump();
    expect((image().image as AssetImage).assetName, EquippedHama.basic);
  });
}
