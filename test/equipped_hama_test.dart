import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_hama/models/hama_item.dart';
import 'package:smart_hama/services/equipped_hama_service.dart';
import 'package:smart_hama/widgets/equipped_hama.dart';
import 'package:smart_hama/widgets/hama_layers.dart';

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
    item(3, '니트 조끼', HamaSlot.outfit),
    item(4, '밤하늘', HamaSlot.background),
    item(5, '나비넥타이', HamaSlot.neck),
    item(6, '진주 목걸이', HamaSlot.neck),
  ];

  test('아무것도 안 입었거나 배경만 있으면 기본 하마', () {
    expect(EquippedHamaService.pick(items, {}), isNull);
    expect(EquippedHamaService.pick(items, {HamaSlot.background: 4}), isNull);
  });

  test('옷 없이 장신구 하나면 피그마 그림 그대로', () {
    expect(
      EquippedHamaService.pick(items, {HamaSlot.hat: 1}),
      const HamaLook('assets/images/hama_custom_crown.png'),
    );
    // 진주 목걸이도 혼자면 보여요
    expect(
      EquippedHamaService.pick(items, {HamaSlot.neck: 6}),
      const HamaLook('assets/images/hama_custom_pearl.png'),
    );
  });

  test('니트 조끼 + 왕관 + 선글라스 + 나비넥타이를 한 번에 (목 장식 → 안경 → 모자)', () {
    expect(
      EquippedHamaService.pick(items, {
        HamaSlot.hat: 1,
        HamaSlot.glasses: 2,
        HamaSlot.outfit: 3,
        HamaSlot.neck: 5,
      }),
      const HamaLook('assets/images/hama_outfit_08.png', [
        'bowtie',
        'sunglasses',
        'crown',
      ]),
    );
  });

  test('진주 목걸이도 옷 위에 겹쳐요 (피그마 진주 그림)', () {
    expect(
      EquippedHamaService.pick(items, {HamaSlot.outfit: 3, HamaSlot.neck: 6}),
      const HamaLook('assets/images/hama_outfit_08.png', ['pearl']),
    );
  });

  test('옷 없이 장신구 두 개면 기본 흰 티셔츠 위에 겹쳐요', () {
    expect(
      EquippedHamaService.pick(items, {HamaSlot.hat: 1, HamaSlot.glasses: 2}),
      const HamaLook(EquippedHamaService.basicOutfit, ['sunglasses', 'crown']),
    );
  });

  test('모든 옷 그림과 장신구에 기준점이 있어요', () {
    for (var i = 1; i <= 15; i++) {
      final n = '$i'.padLeft(2, '0');
      expect(
        LayeredHama.canLayer('assets/images/hama_outfit_$n.png'),
        isTrue,
        reason: n,
      );
    }
    for (final key in [
      'magic_hat',
      'straw_hat',
      'crown',
      'round_glasses',
      'sunglasses',
      'heart_glasses',
      'bowtie',
      'scarf',
      'pearl',
    ]) {
      expect(LayeredHama.hasLayer(key), isTrue, reason: key);
    }
  });

  testWidgets('사거나 입히면 홈·마이페이지 하마가 바로 바뀌고 장신구가 겹쳐져요', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Center(child: EquippedHama(width: 96, height: 117)),
      ),
    );
    Iterable<String> assets() => tester
        .widgetList<Image>(find.byType(Image))
        .map((i) => (i.image as AssetImage).assetName);
    expect(assets(), [EquippedHama.basic]);

    EquippedHamaService.update(items, {
      HamaSlot.outfit: 3,
      HamaSlot.hat: 1,
      HamaSlot.glasses: 2,
    });
    await tester.pump();
    expect(assets(), [
      'assets/images/hama_outfit_08.png',
      'assets/images/hama_layer_sunglasses.png',
      'assets/images/hama_layer_crown.png',
    ]);
    // 왕관까지 전부 상자 안에 들어와요
    final box = tester.getRect(find.byType(EquippedHama));
    for (final e in find.byType(Image).evaluate()) {
      final r = tester.getRect(find.byWidget(e.widget));
      expect(r.top, greaterThanOrEqualTo(box.top - 0.5));
      expect(r.bottom, lessThanOrEqualTo(box.bottom + 0.5));
    }

    EquippedHamaService.clear();
    await tester.pump();
    expect(assets(), [EquippedHama.basic]);
  });
}
