import '../models/hama_item.dart';
import '../models/sticker.dart';
import 'api_client.dart';

class ShopService {
  ShopService._();

  // 판매 중인 스티커 목록 (GET /api/v1/shop/stickers)
  static Future<List<Sticker>> fetchStickers() async {
    final json = await ApiClient.get('/api/v1/shop/stickers');
    final list = json['stickers'] as List? ?? const [];
    return [
      for (final item in list) Sticker.fromJson(item as Map<String, dynamic>),
    ];
  }

  // 스티커 구매 (POST /api/v1/shop/stickers/{id}/purchase)
  static Future<StickerPurchase> purchaseSticker(int stickerId) async {
    final json = await ApiClient.post(
      '/api/v1/shop/stickers/$stickerId/purchase',
    );
    return StickerPurchase.fromJson(json);
  }

  // 하마 꾸미기 상품 목록 (GET /api/v1/shop/items)
  static Future<List<HamaItem>> fetchHamaItems() async {
    final json = await ApiClient.get('/api/v1/shop/items');
    final list = json['items'] as List? ?? const [];
    return [
      for (final item in list) ?HamaItem.fromJson(item as Map<String, dynamic>),
    ];
  }

  // 하마 꾸미기 상품 구매 (POST /api/v1/shop/items/{id}/purchase)
  static Future<HamaItemPurchase> purchaseHamaItem(int itemId) async {
    final json = await ApiClient.post('/api/v1/shop/items/$itemId/purchase');
    return HamaItemPurchase.fromJson(json);
  }

  // 지금 입고 있는 아이템 id (GET /api/v1/users/me/equipped-items) → 자리별로
  static Future<Map<HamaSlot, int>> fetchEquipped() async {
    final json = await ApiClient.get('/api/v1/users/me/equipped-items');
    final list = json['items'] as List? ?? const [];
    return {
      for (final item in list.cast<Map<String, dynamic>>())
        ?HamaSlot.fromKey(item['slot'] as String?): item['item_id'] as int,
    };
  }

  // 아이템 입히기 (PUT /api/v1/users/me/equipped-items/{slot})
  static Future<void> equip(HamaSlot slot, int itemId) async {
    await ApiClient.put(
      '/api/v1/users/me/equipped-items/${slot.key}',
      body: {'item_id': itemId},
    );
  }

  // 아이템 벗기기 (DELETE /api/v1/users/me/equipped-items/{slot})
  static Future<void> unequip(HamaSlot slot) =>
      ApiClient.delete('/api/v1/users/me/equipped-items/${slot.key}');

  // 내가 산 스티커 (GET /api/v1/users/me/items) → 종류별로 묶어서
  static Future<List<OwnedSticker>> fetchMyStickers() async {
    final json = await ApiClient.get('/api/v1/users/me/items');
    final list = json['items'] as List? ?? const [];
    return OwnedSticker.group([
      // 꾸미기 아이템(customization)도 같이 와서 스티커만 골라요
      for (final item in list.cast<Map<String, dynamic>>())
        if ((item['item_type'] ?? 'sticker') == 'sticker')
          UserItem.fromJson(item),
    ]);
  }
}
