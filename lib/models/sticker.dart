// 샵 스티커 하나 (GET /api/v1/shop/stickers 의 stickers[])
class Sticker {
  const Sticker({
    required this.id,
    required this.name,
    required this.price,
    required this.imageUrl,
    required this.isOwned,
  });

  final int id;
  final String name;
  final int price;
  final String imageUrl;
  final bool isOwned; // 이미 산 스티커인지 (서버는 같은 스티커를 두 번 못 사게 해요)

  Sticker copyWith({bool? isOwned}) => Sticker(
    id: id,
    name: name,
    price: price,
    imageUrl: imageUrl,
    isOwned: isOwned ?? this.isOwned,
  );

  factory Sticker.fromJson(Map<String, dynamic> json) => Sticker(
    id: json['id'] as int,
    name: json['name'] as String? ?? '',
    price: json['price'] as int? ?? 0,
    imageUrl: json['image_url'] as String? ?? '',
    isOwned: json['is_owned'] as bool? ?? false,
  );
}

// 스티커 구매 결과 (POST /api/v1/shop/stickers/{id}/purchase)
class StickerPurchase {
  const StickerPurchase({required this.balance, required this.message});

  final int balance; // 구매 후 남은 코인
  final String message;

  factory StickerPurchase.fromJson(Map<String, dynamic> json) =>
      StickerPurchase(
        balance: json['balance'] as int? ?? 0,
        message: json['message'] as String? ?? '구매했어요!',
      );
}
