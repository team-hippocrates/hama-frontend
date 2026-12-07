import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../models/hama_item.dart';
import '../../services/shop_service.dart';
import '../../services/user_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/hama_item_art.dart';
import 'widgets/purchase_dialog.dart';

// 샵 "하마 꾸미기" 탭 (피그마 "똑똑 SHOP - 하마 꾸미기" 954:2328 외)
// 아이템을 눌러 공짜로 입어 보고, 안 가진 건 사고, 가진 건 입히거나 벗겨요
class HamaCustomizeView extends StatefulWidget {
  const HamaCustomizeView({super.key, required this.header, this.initialItems});

  final Widget header; // 샵 제목 + 스티커/하마 꾸미기 탭
  // 미리보기·테스트용: 넣으면 서버에서 받지 않고 이 목록을 보여줘요
  final List<HamaItem>? initialItems;

  @override
  State<HamaCustomizeView> createState() => _HamaCustomizeViewState();
}

class _HamaCustomizeViewState extends State<HamaCustomizeView> {
  List<HamaItem>? _items; // 불러오기 전엔 null
  String? _error;
  bool _busy = false; // 구매·착용 중엔 버튼을 막아요

  Map<HamaSlot, int> _equipped = {}; // 서버에 저장된 착용 아이템
  Map<HamaSlot, int?> _trying = {}; // 지금 미리보기로 입어 보는 아이템
  HamaSlot _slot = HamaSlot.hat; // 아래 분류 탭
  HamaSlot? _lastWorn; // 하마 그림에 보여줄 자리 (마지막에 고른 모자·안경·목 장식)
  HamaItem? _focus; // 마지막에 누른 아이템 (구매 버튼용)

  @override
  void initState() {
    super.initState();
    if (widget.initialItems != null) {
      _items = widget.initialItems;
    } else {
      _load();
    }
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final results = await Future.wait<Object>([
        ShopService.fetchHamaItems(),
        ShopService.fetchEquipped(),
      ]);
      final items = results[0] as List<HamaItem>;
      final equipped = results[1] as Map<HamaSlot, int>;
      if (!mounted) return;
      setState(() {
        _items = items;
        _equipped = equipped;
        _trying = {...equipped};
        _focus = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    }
  }

  void _showSnack(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  HamaItem? _itemById(int? id) {
    if (id == null) return null;
    for (final item in _items ?? const <HamaItem>[]) {
      if (item.id == id) return item;
    }
    return null;
  }

  // 하마 그림에 보여줄 아이템: 마지막에 고른 자리 → 없으면 모자·안경·목 장식 순서
  HamaItem? get _wearing {
    final last = _lastWorn;
    if (last != null && _trying[last] != null) return _itemById(_trying[last]);
    for (final slot in [HamaSlot.hat, HamaSlot.glasses, HamaSlot.neck]) {
      final item = _itemById(_trying[slot]);
      if (item != null) return item;
    }
    return null;
  }

  void _tapItem(HamaItem item) {
    setState(() {
      if (_trying[item.slot] == item.id) {
        // 한 번 더 누르면 벗어요
        _trying[item.slot] = null;
        _focus = null;
      } else {
        _trying[item.slot] = item.id;
        _focus = item;
        if (item.slot != HamaSlot.background) _lastWorn = item.slot;
      }
    });
  }

  void _tapBasicBackground() {
    setState(() {
      _trying[HamaSlot.background] = null;
      _focus = null;
    });
  }

  // 모두 벗기기 (미리보기만 바뀌어요)
  void _takeOffAll() {
    setState(() {
      _trying = {};
      _focus = null;
    });
  }

  // 지금 미리보기 중 "입히기"로 저장할 자리 (가진 아이템이거나 벗긴 자리만)
  Map<HamaSlot, int?> get _changes {
    final changes = <HamaSlot, int?>{};
    for (final slot in HamaSlot.values) {
      final want = _trying[slot];
      if (want == _equipped[slot]) continue;
      if (want != null && !(_itemById(want)?.isOwned ?? false)) continue;
      changes[slot] = want;
    }
    return changes;
  }

  // 지금 사려는 아이템 (마지막에 누른 안 가진 아이템을 입어 보는 중일 때)
  HamaItem? get _toBuy {
    final focus = _focus;
    if (focus == null || focus.isOwned) return null;
    return _trying[focus.slot] == focus.id ? focus : null;
  }

  Future<void> _buy(HamaItem item) async {
    if (_busy) return;
    final ok = await showPurchaseDialog(
      context,
      category: item.slot.label,
      name: item.name,
      imageUrl: item.imageUrl,
      image: HamaItemThumb(look: HamaItemLook.of(item), scale: 96 / 70),
      coin: UserService.coin.value ?? 0,
      price: item.price,
      notice: '구매하면 바로 착용돼요.\n구매한 아이템은 환불할 수 없어요.',
    );
    if (ok != true || !mounted) return;

    setState(() => _busy = true);
    try {
      final result = await ShopService.purchaseHamaItem(item.id);
      if (!mounted) return;
      UserService.coin.value = result.balance; // 홈·마이페이지 코인도 같이 바뀌어요
      setState(() {
        _items = [
          for (final i in _items ?? const <HamaItem>[])
            i.id == item.id ? i.copyWith(isOwned: true) : i,
        ];
        _focus = null;
      });
      // 구매하면 바로 입혀요
      await ShopService.equip(item.slot, item.id);
      if (!mounted) return;
      setState(() => _equipped[item.slot] = item.id);
      _showSnack(result.message);
    } catch (e) {
      if (mounted) _showSnack(e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveChanges() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      for (final MapEntry(key: slot, value: itemId) in _changes.entries) {
        if (itemId == null) {
          await ShopService.unequip(slot);
          _equipped.remove(slot);
        } else {
          await ShopService.equip(slot, itemId);
          _equipped[slot] = itemId;
        }
      }
      if (!mounted) return;
      setState(() => _focus = null);
      _showSnack('하마에게 입혔어요!');
    } catch (e) {
      if (mounted) _showSnack(e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final toBuy = _toBuy;
    final hasChanges = toBuy == null && _items != null && _changes.isNotEmpty;

    return Column(
      children: [
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => Future.wait([_load(), UserService.refresh()]),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              children: [
                widget.header,
                const SizedBox(height: 11), // 탭 아래(172) ~ 카드 위(183)
                _preview(),
                const SizedBox(height: 16), // 카드 아래(439) ~ 분류 탭 위(455)
                _slotTabs(),
                const SizedBox(height: 19),
                _body(),
              ],
            ),
          ),
        ),
        if (toBuy != null)
          _bottomBar(
            text: toBuy.slot == HamaSlot.background
                ? '${toBuy.price}코인으로 ${toBuy.name} 배경 구매하기'
                : '${toBuy.price}코인으로 ${toBuy.name} 구매하기',
            left: (UserService.coin.value ?? 0) - toBuy.price,
            onTap: () => _buy(toBuy),
          )
        else if (hasChanges)
          // 피그마에 없는 버튼: 가진 아이템을 입혀 보고 저장할 때
          _bottomBar(text: '이대로 하마에게 입히기', onTap: _saveChanges),
      ],
    );
  }

  // 미리보기 카드 (350x256, 둥글기 28)
  Widget _preview() {
    return Container(
      height: 256,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(28)),
      child: Stack(
        children: [
          Positioned.fill(
            child: HamaPreviewScene(
              wearing: _wearing,
              background: _itemById(_trying[HamaSlot.background]),
            ),
          ),
          // "입어 보기는 무료"
          Positioned(
            left: 14,
            top: 14,
            child: Container(
              height: 29,
              padding: const EdgeInsets.symmetric(horizontal: 11),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '입어 보기는 무료',
                style: AppTextStyles.noto(
                  12,
                  FontWeight.w800,
                  color: AppColors.blueDeep,
                ),
              ),
            ),
          ),
          // 모두 벗기기
          Positioned(
            right: 12,
            top: 10,
            child: Semantics(
              button: true,
              label: '모두 벗기기',
              child: GestureDetector(
                onTap: _takeOffAll,
                child: Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: AppColors.surface,
                    shape: BoxShape.circle,
                  ),
                  child: SvgPicture.asset(
                    'assets/icons/ic_reset.svg',
                    width: 20,
                    height: 20,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 모자 / 안경 / 목 장식 / 배경 (48 높이, 선택된 칸은 흰색)
  Widget _slotTabs() {
    return Container(
      height: 48,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.chip,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          for (final slot in HamaSlot.values)
            Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _slot = slot),
                child: Container(
                  alignment: Alignment.center,
                  decoration: slot == _slot
                      ? BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x0F000000),
                              blurRadius: 4,
                              offset: Offset(0, 1),
                            ),
                          ],
                        )
                      : null,
                  child: Text(
                    slot.label,
                    style: AppTextStyles.noto(
                      15,
                      slot == _slot ? FontWeight.w700 : FontWeight.w500,
                      color: slot == _slot
                          ? AppColors.textPrimary
                          : AppColors.textSecondary,
                      lineHeight: 20,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _body() {
    final items = _items;
    if (_error != null && items == null) {
      return Padding(
        padding: const EdgeInsets.only(top: 24),
        child: Column(
          spacing: 12,
          children: [
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: AppTextStyles.subtitle,
            ),
            TextButton(onPressed: _load, child: const Text('다시 시도')),
          ],
        ),
      );
    }
    if (items == null) {
      return const Padding(
        padding: EdgeInsets.only(top: 32),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    final cards = <Widget>[
      if (_slot == HamaSlot.background) _basicBackgroundCard(),
      for (final item in items.where((i) => i.slot == _slot)) _itemCard(item),
    ];
    if (cards.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(top: 24),
        child: Text(
          '지금은 판매 중인 ${_slot.label} 아이템이 없어요',
          textAlign: TextAlign.center,
          style: AppTextStyles.subtitle,
        ),
      );
    }

    // 한 줄에 3개 (카드 사이 10)
    return Column(
      spacing: 10,
      children: [
        for (var row = 0; row < cards.length; row += 3)
          Row(
            spacing: 10,
            children: [
              for (var col = 0; col < 3; col++)
                Expanded(
                  child: row + col < cards.length
                      ? cards[row + col]
                      : const SizedBox.shrink(),
                ),
            ],
          ),
      ],
    );
  }

  Widget _itemCard(HamaItem item) {
    final trying = _trying[item.slot] == item.id;
    final equipped = _equipped[item.slot] == item.id;
    final (status, strong) = switch (item) {
      _ when equipped => ('착용 중', trying),
      _ when trying => ('입어 보는 중', true),
      HamaItem(isOwned: true) => ('보유 중', false),
      _ => ('${item.price}코인', false),
    };
    return _card(
      selected: trying,
      thumb: HamaItemThumb(look: HamaItemLook.of(item)),
      name: item.name,
      status: status,
      strongStatus: strong,
      onTap: _busy ? null : () => _tapItem(item),
    );
  }

  // 기본 배경 (늘 가지고 있어요)
  Widget _basicBackgroundCard() {
    final bgTrying = _trying[HamaSlot.background];
    final bgEquipped = _equipped[HamaSlot.background];
    final trying = bgTrying == null && bgEquipped != null; // 기본으로 되돌려 보는 중
    final equipped = bgEquipped == null;
    return _card(
      selected: trying || (equipped && bgTrying == null),
      thumb: const HamaItemThumb(look: HamaItemLook.basicBackground),
      name: '기본',
      status: equipped ? '착용 중' : (trying ? '입어 보는 중' : '보유 중'),
      strongStatus: trying,
      onTap: _busy ? null : _tapBasicBackground,
    );
  }

  // 아이템 카드 (110x124, 둥글기 18)
  Widget _card({
    required bool selected,
    required Widget thumb,
    required String name,
    required String status,
    required bool strongStatus,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 124,
        padding: EdgeInsets.fromLTRB(
          selected ? 9 : 10,
          selected ? 9 : 10,
          selected ? 9 : 10,
          0,
        ),
        decoration: BoxDecoration(
          color: selected ? AppColors.blueLight : AppColors.surface,
          border: Border.all(
            color: selected ? AppColors.blue : AppColors.border,
            width: selected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          children: [
            Container(
              height: 56,
              width: double.infinity,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? AppColors.surface : AppColors.background,
                borderRadius: BorderRadius.circular(14),
              ),
              child: thumb,
            ),
            const SizedBox(height: 13), // 4 + gap 5 + 4
            Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.noto(13, FontWeight.w700, lineHeight: 17),
            ),
            const SizedBox(height: 4),
            Text(
              status,
              style: AppTextStyles.noto(
                12,
                strongStatus ? FontWeight.w700 : FontWeight.w500,
                color: strongStatus
                    ? AppColors.blueDeep
                    : AppColors.textSecondary,
                lineHeight: 16,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 아래 고정: "구매 후 남는 코인" + 큰 버튼 (피그마 "똑똑 SHOP - 구매 확인 팝업" 뒤 화면 기준)
  Widget _bottomBar({
    required String text,
    required VoidCallback onTap,
    int? left,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          if (left != null)
            Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 4,
              children: [
                Text(
                  '구매 후 남는 코인',
                  style: AppTextStyles.noto(
                    13,
                    FontWeight.w500,
                    color: AppColors.textSecondary,
                    lineHeight: 18,
                  ),
                ),
                _coin(14, 8),
                Text(
                  '$left',
                  style: AppTextStyles.noto(
                    13,
                    FontWeight.w700,
                    color: left < 0 ? AppColors.danger : AppColors.textPrimary,
                    lineHeight: 18,
                  ),
                ),
              ],
            ),
          GestureDetector(
            onTap: _busy ? null : onTap,
            child: Container(
              height: 52,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _busy ? AppColors.blueDisabled : AppColors.blue,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 6,
                children: [
                  if (left != null) _coin(18, 11),
                  Flexible(
                    child: Text(
                      text,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.noto(
                        16,
                        FontWeight.w700,
                        color: AppColors.textOnButton,
                        lineHeight: 22,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _coin(double size, double fontSize) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: AppColors.coin,
        shape: BoxShape.circle,
      ),
      child: Text(
        'C',
        style: AppTextStyles.noto(
          fontSize,
          FontWeight.w900,
          color: AppColors.coinText,
          lineHeight: size,
        ),
      ),
    );
  }
}
