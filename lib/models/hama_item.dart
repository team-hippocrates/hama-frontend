// 하마 꾸미기 아이템을 입히는 자리 (서버 equip_slot)
enum HamaSlot {
  hat('hat', '모자'),
  glasses('glasses', '안경'),
  neck('neck', '목 장식'),
  background('background', '배경');

  const HamaSlot(this.key, this.label);

  final String key; // 서버 값
  final String label; // 화면 글자 (탭, 구매 팝업 태그)

  static HamaSlot? fromKey(String? key) {
    for (final slot in values) {
      if (slot.key == key) return slot;
    }
    return null;
  }
}

// 하마 꾸미기 상품 하나 (GET /api/v1/shop/items 의 items[])
class HamaItem {
  const HamaItem({
    required this.id,
    required this.name,
    required this.price,
    required this.imageUrl,
    required this.isOwned,
    required this.slot,
  });

  final int id;
  final String name;
  final int price;
  final String imageUrl;
  final bool isOwned;
  final HamaSlot slot;

  HamaItem copyWith({bool? isOwned}) => HamaItem(
    id: id,
    name: name,
    price: price,
    imageUrl: imageUrl,
    isOwned: isOwned ?? this.isOwned,
    slot: slot,
  );

  // 슬롯을 모르는 상품이면 null (화면에 안 보여줘요)
  static HamaItem? fromJson(Map<String, dynamic> json) {
    final slot = HamaSlot.fromKey(json['equip_slot'] as String?);
    if (slot == null) return null;
    return HamaItem(
      id: json['id'] as int,
      name: json['name'] as String? ?? '',
      price: json['price'] as int? ?? 0,
      imageUrl: json['image_url'] as String? ?? '',
      isOwned: json['is_owned'] as bool? ?? false,
      slot: slot,
    );
  }
}

// 꾸미기 상품 구매 결과 (POST /api/v1/shop/items/{id}/purchase)
class HamaItemPurchase {
  const HamaItemPurchase({required this.balance, required this.message});

  final int balance; // 구매 후 남은 코인
  final String message;

  factory HamaItemPurchase.fromJson(Map<String, dynamic> json) =>
      HamaItemPurchase(
        balance: json['balance'] as int? ?? 0,
        message: json['message'] as String? ?? '구매했어요!',
      );
}
