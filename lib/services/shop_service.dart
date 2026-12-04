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
}
