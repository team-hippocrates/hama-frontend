import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/hama_item.dart';
import '../widgets/hama_item_art.dart';
import 'shop_service.dart';

// 하마 꾸미기에서 입힌 모습을 홈·마이페이지 하마에도 보여 줘요
// 화면에서는 ValueListenableBuilder 로 image 값을 지켜보면 돼요
class EquippedHamaService {
  EquippedHamaService._();

  // 보여 줄 하마 그림 (null 이면 기본 하마)
  static final image = ValueNotifier<String?>(null);

  static const _lastSlotKey = 'hama_last_equipped_slot';

  // 서버에서 착용 아이템을 다시 받아요 (실패해도 기본 하마 그대로라 괜찮아요)
  static Future<void> refresh() async {
    try {
      final results = await Future.wait<Object>([
        ShopService.fetchHamaItems(),
        ShopService.fetchEquipped(),
      ]);
      final prefs = await SharedPreferences.getInstance();
      final last = HamaSlot.fromKey(prefs.getString(_lastSlotKey));
      image.value = pick(
        results[0] as List<HamaItem>,
        results[1] as Map<HamaSlot, int>,
        last: last,
      );
    } catch (e) {
      debugPrint('착용 아이템 불러오기 실패: $e');
    }
  }

  // 꾸미기 화면에서 사거나 입혔을 때 바로 바꿔요
  // last: 방금 입힌 자리 (여러 개를 입었으면 이 자리 그림을 보여 줘요)
  static Future<void> update(
    List<HamaItem> items,
    Map<HamaSlot, int> equipped, {
    HamaSlot? last,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    if (last != null) await prefs.setString(_lastSlotKey, last.key);
    image.value = pick(
      items,
      equipped,
      last: last ?? HamaSlot.fromKey(prefs.getString(_lastSlotKey)),
    );
  }

  // 아이템 그림은 "그 아이템 하나를 입은 하마 통그림"이라 겹칠 수 없어요
  // → 마지막에 입힌 자리 → 모자 · 안경 · 목 장식 · 옷 세트 순서로 하나만 (배경은 빼요)
  static String? pick(
    List<HamaItem> items,
    Map<HamaSlot, int> equipped, {
    HamaSlot? last,
  }) {
    String? hamaOf(HamaSlot slot) {
      final id = equipped[slot];
      if (id == null) return null;
      for (final item in items) {
        if (item.id == id) return HamaItemLook.of(item)?.hama;
      }
      return null;
    }

    const order = [
      HamaSlot.hat,
      HamaSlot.glasses,
      HamaSlot.neck,
      HamaSlot.outfit,
    ];
    if (last != null && order.contains(last)) {
      final found = hamaOf(last);
      if (found != null) return found;
    }
    for (final slot in order) {
      final found = hamaOf(slot);
      if (found != null) return found;
    }
    return null;
  }

  // 로그아웃할 때 이전 사용자 모습을 지워요
  static Future<void> clear() async {
    image.value = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_lastSlotKey);
  }
}
