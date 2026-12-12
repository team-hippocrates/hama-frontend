import 'package:flutter/foundation.dart';
import '../models/hama_item.dart';
import '../widgets/hama_backdrop.dart';
import '../widgets/hama_item_art.dart';
import 'shop_service.dart';

// 홈·마이페이지 하마에 보여 줄 모습
// image: 하마 그림 (옷 입은 하마, 또는 장신구 하나만 입은 피그마 그림)
// layers: 그 위에 겹칠 장신구 (목 장식 → 안경 → 모자 순서)
@immutable
class HamaLook {
  const HamaLook(this.image, [this.layers = const []]);
  final String image;
  final List<String> layers;

  @override
  bool operator ==(Object other) =>
      other is HamaLook &&
      other.image == image &&
      listEquals(other.layers, layers);

  @override
  int get hashCode => Object.hash(image, Object.hashAll(layers));

  @override
  String toString() => 'HamaLook($image, $layers)';
}

// 하마 꾸미기에서 입힌 모습을 홈·마이페이지 하마에도 보여 줘요
// 화면에서는 ValueListenableBuilder 로 look 값을 지켜보면 돼요
class EquippedHamaService {
  EquippedHamaService._();

  // 보여 줄 모습 (null 이면 기본 하마)
  static final look = ValueNotifier<HamaLook?>(null);

  // 홈·마이페이지 카드 배경 (꾸미기에서 입힌 배경)
  static final backdrop = ValueNotifier<HamaBackdrop>(HamaBackdrop.basic);

  // 아무 옷도 안 골랐을 때 입는 기본 옷 (흰 티셔츠)
  static const basicOutfit = 'assets/images/hama_outfit_01.png';

  // 서버에서 착용 아이템을 다시 받아요 (실패해도 기본 하마 그대로라 괜찮아요)
  static Future<void> refresh() async {
    try {
      final results = await Future.wait<Object>([
        ShopService.fetchHamaItems(),
        ShopService.fetchEquipped(),
      ]);
      update(results[0] as List<HamaItem>, results[1] as Map<HamaSlot, int>);
    } catch (e) {
      debugPrint('착용 아이템 불러오기 실패: $e');
    }
  }

  // 꾸미기 화면에서 사거나 입혔을 때 바로 바꿔요
  static void update(List<HamaItem> items, Map<HamaSlot, int> equipped) {
    look.value = pick(items, equipped);
    final bgId = equipped[HamaSlot.background];
    backdrop.value = HamaBackdrop.of(
      bgId == null ? null : items.where((i) => i.id == bgId).firstOrNull,
    );
  }

  // 옷 세트 위에 모자·안경·목 장식을 모두 겹쳐요 (배경은 빼요)
  // - 아무것도 안 입었으면 null (기본 하마)
  // - 옷 없이 장신구 하나만이면 피그마 그림 그대로 (흰 티셔츠 하마 + 그 장신구)
  static HamaLook? pick(List<HamaItem> items, Map<HamaSlot, int> equipped) {
    HamaItemLook? lookOf(HamaSlot slot) {
      final id = equipped[slot];
      if (id == null) return null;
      for (final item in items) {
        if (item.id == id) return HamaItemLook.of(item);
      }
      return null;
    }

    final outfit = lookOf(HamaSlot.outfit)?.hama;
    // 아래부터 위로: 목 장식 → 안경 → 모자
    final accessories = [
      for (final slot in const [HamaSlot.neck, HamaSlot.glasses, HamaSlot.hat])
        ?lookOf(slot),
    ];

    if (outfit == null && accessories.length == 1) {
      final only = accessories.single.hama;
      return only == null ? null : HamaLook(only);
    }
    final layers = [for (final a in accessories) ?a.layer];
    if (outfit == null && layers.isEmpty) return null;
    return HamaLook(outfit ?? basicOutfit, layers);
  }

  // 로그아웃할 때 이전 사용자 모습을 지워요
  static void clear() {
    look.value = null;
    backdrop.value = HamaBackdrop.basic;
  }
}
