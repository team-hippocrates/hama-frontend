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

// 내가 산 아이템 한 번 (GET /api/v1/users/me/items 의 items[])
class UserItem {
  const UserItem({
    required this.itemId,
    required this.name,
    required this.imageUrl,
    required this.purchasedAt,
  });

  final int itemId;
  final String name;
  final String imageUrl;
  final DateTime purchasedAt;

  factory UserItem.fromJson(Map<String, dynamic> json) => UserItem(
    itemId: json['item_id'] as int,
    name: json['name'] as String? ?? '',
    imageUrl: json['image_url'] as String? ?? '',
    purchasedAt:
        DateTime.tryParse(json['purchased_at'] as String? ?? '')?.toLocal() ??
        DateTime.now(),
  );
}

// 보관함에 보여줄 스티커 한 종류 (같은 스티커를 여러 번 샀으면 count 가 늘어요)
class OwnedSticker {
  const OwnedSticker({
    required this.itemId,
    required this.name,
    required this.imageUrl,
    required this.count,
    required this.lastPurchasedAt,
  });

  final int itemId;
  final String name;
  final String imageUrl;
  final int count;
  final DateTime lastPurchasedAt; // 가장 최근에 산 날

  // 산 기록을 스티커 종류별로 묶어요 (최근에 산 순서)
  static List<OwnedSticker> group(List<UserItem> items) {
    final byId = <int, OwnedSticker>{};
    for (final item in items) {
      final prev = byId[item.itemId];
      byId[item.itemId] = OwnedSticker(
        itemId: item.itemId,
        name: item.name,
        imageUrl: item.imageUrl,
        count: (prev?.count ?? 0) + 1,
        lastPurchasedAt:
            prev != null && prev.lastPurchasedAt.isAfter(item.purchasedAt)
            ? prev.lastPurchasedAt
            : item.purchasedAt,
      );
    }
    return byId.values.toList()
      ..sort((a, b) => b.lastPurchasedAt.compareTo(a.lastPurchasedAt));
  }
}
