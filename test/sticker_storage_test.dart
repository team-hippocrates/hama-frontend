import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_hama/models/sticker.dart';
import 'package:smart_hama/screens/shop/sticker_storage_screen.dart';

void main() {
  UserItem item(int id, String name, String at) => UserItem.fromJson({
    'item_id': id,
    'name': name,
    'image_url': 'https://example.com/$id.png',
    'purchased_at': at,
  });

  test('같은 스티커는 한 장으로 묶고 개수·최근 획득일을 세요', () {
    final stickers = OwnedSticker.group([
      item(1, '쿠키먹는 하마', '2026-11-20T10:00:00Z'),
      item(2, '하트 하마', '2026-11-05T10:00:00Z'),
      item(1, '쿠키먹는 하마', '2026-11-02T10:00:00Z'),
    ]);

    expect(stickers.map((s) => s.name), ['쿠키먹는 하마', '하트 하마']);
    expect(stickers.first.count, 2);
    expect(stickers.first.lastPurchasedAt.day, 20);
    expect(stickers.last.count, 1);
  });

  test('산 게 없으면 빈 목록', () {
    expect(OwnedSticker.group(const []), isEmpty);
  });

  testWidgets('스티커를 누르면 크게 보기 + 보내기 팝업', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: StickerStorageScreen(
          initialStickers: OwnedSticker.group([
            item(1, '쿠키먹는 하마', '2026-11-20T10:00:00Z'),
          ]),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('쿠키먹는 하마'));
    await tester.pumpAndSettle();

    expect(find.byType(Dialog), findsOneWidget);
    expect(find.text('보내기'), findsOneWidget);
    expect(find.textContaining('카카오톡으로 보내거나'), findsOneWidget);

    await tester.tap(find.text('닫기'));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);
  });
}
