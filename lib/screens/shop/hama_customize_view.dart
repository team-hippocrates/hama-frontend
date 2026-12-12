import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../models/hama_item.dart';
import '../../services/shop_service.dart';
import '../../services/user_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/hama_item_art.dart';
import '../main_screen.dart';
import 'widgets/purchase_dialog.dart';
import '../../services/equipped_hama_service.dart';

// 샵 "하마 꾸미기" 탭 (피그마 "똑똑 SHOP - 하마 꾸미기" 954:2328 외)
// 안 가진 아이템은 눌러서 공짜로 입어 보고 사요. 가진 아이템은 누르면 바로 입히고, 입고 있으면 바로 벗겨요
class HamaCustomizeView extends StatefulWidget {
  const HamaCustomizeView({
    super.key,
    required this.header,
    this.initialItems,
    this.initialEquipped = const {},
  });

  final Widget header; // 샵 제목 + 스티커/하마 꾸미기 탭
  // 미리보기·테스트용: 넣으면 서버에서 받지 않고 이 목록을 보여줘요
  final List<HamaItem>? initialItems;
  final Map<HamaSlot, int> initialEquipped; // initialItems 와 같이: 지금 입고 있는 아이템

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
      _equipped = {...widget.initialEquipped};
      _trying = {...widget.initialEquipped};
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
      EquippedHamaService.update(items, equipped);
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
    for (final slot in HamaSlot.values.where((s) => s.isAccessory)) {
      final item = _itemById(_trying[slot]);
      if (item != null) return item;
    }
    return null;
  }

  // 미리보기 하마: 홈·마이페이지와 똑같이 옷 위에 장신구를 모두 겹쳐요
  HamaLook? get _previewLook => EquippedHamaService.pick(_items ?? const [], {
    for (final MapEntry(key: slot, value: id) in _trying.entries) slot: ?id,
  });

  // 아이템 카드를 눌렀을 때
  // - 안 가진 아이템: 공짜로 입어 보기 (한 번 더 누르면 원래 입던 것으로)
  // - 가진 아이템: 바로 입히기 / 입고 있으면 바로 벗기기 (서버에 저장 → 홈·마이페이지도 같이)
  void _tapItem(HamaItem item) {
    if (!item.isOwned) {
      setState(() {
        if (_trying[item.slot] == item.id) {
          _trying[item.slot] = _equipped[item.slot];
          _focus = null;
        } else {
          _trying[item.slot] = item.id;
          _focus = item;
          if (item.slot.isAccessory) _lastWorn = item.slot;
        }
      });
      return;
    }
    if (item.slot.isAccessory) _lastWorn = item.slot;
    _setSlot(item.slot, _equipped[item.slot] == item.id ? null : item);
  }

  // 기본 배경 · 기본 옷(흰 티셔츠): 서버 상품이 아니라 "아무것도 안 입은 상태"예요
  void _tapBasic(HamaSlot slot) => _setSlot(slot, null);

  // 한 자리를 입히거나(item) 벗기고(null) 서버에 바로 저장해요
  Future<void> _setSlot(HamaSlot slot, HamaItem? item) async {
    if (_busy) return;
    final before = _itemById(_equipped[slot]);
    if (item?.id == before?.id) {
      // 이미 그 상태면 입어 보던 것만 되돌려요
      setState(() {
        _trying[slot] = _equipped[slot];
        _focus = null;
      });
      return;
    }
    setState(() => _busy = true);
    try {
      if (item == null) {
        await ShopService.unequip(slot);
        _equipped.remove(slot);
      } else {
        await ShopService.equip(slot, item.id);
        _equipped[slot] = item.id;
      }
      if (!mounted) return;
      setState(() {
        _trying[slot] = item?.id;
        _focus = null;
      });
      EquippedHamaService.update(_items ?? const [], _equipped);
      _showSnack(_doneMessage(slot, item, before));
    } catch (e) {
      if (mounted) _showSnack(e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _doneMessage(HamaSlot slot, HamaItem? item, HamaItem? before) {
    if (slot == HamaSlot.background) {
      return item == null ? '기본 배경으로 바꿨어요' : '${item.name} 배경으로 바꿨어요';
    }
    if (item != null) return '${item.name}${_objectParticle(item.name)} 입혔어요';
    if (slot == HamaSlot.outfit) return '흰 티셔츠로 갈아입었어요';
    final name = before?.name ?? slot.label;
    return '$name${_objectParticle(name)} 벗었어요';
  }

  // 이름 끝 글자에 받침이 있으면 "을", 없으면 "를" (왕관을 / 나비넥타이를)
  static String _objectParticle(String word) {
    if (word.isEmpty) return '을';
    final code = word.codeUnitAt(word.length - 1);
    if (code < 0xAC00 || code > 0xD7A3) return '을';
    return (code - 0xAC00) % 28 == 0 ? '를' : '을';
  }

  // 모두 벗기기: 입고 있는 것(배경 포함)을 모두 벗고 서버에 바로 저장해요
  Future<void> _takeOffAll() async {
    if (_busy) return;
    final worn = [..._equipped.keys];
    if (worn.isEmpty) {
      setState(() {
        _trying = {};
        _focus = null;
      });
      return;
    }
    setState(() => _busy = true);
    try {
      for (final slot in worn) {
        await ShopService.unequip(slot);
        _equipped.remove(slot);
      }
      if (!mounted) return;
      setState(() {
        _trying = {};
        _focus = null;
      });
      EquippedHamaService.update(_items ?? const [], _equipped);
      _showSnack('모두 벗었어요');
    } catch (e) {
      if (mounted) {
        setState(() => _trying = {..._equipped});
        _showSnack(e.toString());
      }
      EquippedHamaService.update(_items ?? const [], _equipped);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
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
      // 구매하면 바로 입혀요 (벗고 싶으면 카드를 한 번 더 누르면 돼요)
      await ShopService.equip(item.slot, item.id);
      if (!mounted) return;
      setState(() {
        _equipped[item.slot] = item.id;
        _trying[item.slot] = item.id;
      });
      // 홈·마이페이지 하마도 방금 산 아이템을 입은 모습으로
      EquippedHamaService.update(_items ?? const [], _equipped);
      _showSnack(result.message);
    } catch (e) {
      // 사거나 입히다 실패하면 미리보기를 서버에 입은 모습으로 되돌려요
      if (mounted) setState(() => _trying[item.slot] = _equipped[item.slot]);
      if (mounted) _showSnack(e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final toBuy = _toBuy;
    final coin = UserService.coin.value ?? 0;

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
                // 카드 아래 ~ 분류 탭 ~ 아이템: 모자·안경·목 장식 프레임은 16/19,
                // 옷 세트·배경 프레임은 14/14 (피그마 그대로)
                SizedBox(height: _slot.isAccessory ? 16 : 14),
                _slotTabs(),
                SizedBox(height: _slot.isAccessory ? 19 : 14),
                _body(),
              ],
            ),
          ),
        ),
        if (toBuy != null && coin >= toBuy.price)
          _bottomBar(
            text: '구매하기',
            showCoin: true,
            left: coin - toBuy.price,
            onTap: () => _buy(toBuy),
          )
        else if (toBuy != null)
          // 코인이 모자라면 빨간 안내 + 퀴즈 탭으로 가는 버튼 (피그마 1309:2713)
          _bottomBar(
            text: '퀴즈 풀고 코인 모으기',
            notice:
                '${toBuy.name}${_objectParticle(toBuy.name)} 사려면 '
                '코인이 ${toBuy.price - coin}개 더 필요해요',
            noticeColor: AppColors.danger,
            onTap: () => MainScreen.selectTab(context, 1),
          ),
      ],
    );
  }

  // 미리보기 카드 (350x256, 옷 세트 탭은 350x212, 둥글기 28)
  Widget _preview() {
    final outfitTab = _slot == HamaSlot.outfit;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
      height: outfitTab ? 212 : 256,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(28)),
      child: Stack(
        children: [
          Positioned.fill(
            child: HamaPreviewScene(
              look: _previewLook,
              wearing: _wearing,
              background: _itemById(_trying[HamaSlot.background]),
              outfit: _itemById(_trying[HamaSlot.outfit]),
              showOutfit: outfitTab,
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

  // 모자 / 안경 / 목 장식 / 옷 세트 / 배경 아이콘 탭 (48 높이, 선택된 칸은 흰색)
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
              child: Semantics(
                button: true,
                selected: slot == _slot,
                label: slot.label,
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
                    // 아이콘은 회색(#8A929C) 하나, 선택되면 진한 글자색
                    child: SvgPicture.asset(
                      slot.icon,
                      width: 24,
                      height: 24,
                      colorFilter: slot == _slot
                          ? const ColorFilter.mode(
                              AppColors.textPrimary,
                              BlendMode.srcIn,
                            )
                          : null,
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
      if (_slot == HamaSlot.background || _slot == HamaSlot.outfit)
        _basicCard(_slot),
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

    // 3칸 격자 (110x124 카드, 간격 10). 옷 세트도 15개를 다 펼치고 화면 전체가 스크롤돼요
    // (피그마 1293:2441 ~ 4723, 프레임 높이 1267)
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
      owned: item.isOwned,
      onTap: _busy ? null : () => _tapItem(item),
    );
  }

  // 기본 배경 · 기본 옷 "흰 티셔츠" (늘 가지고 있어요, 피그마 1286:2526 / 1293:2441)
  Widget _basicCard(HamaSlot slot) {
    final trying = _trying[slot] == null;
    final equipped = _equipped[slot] == null;
    return _card(
      selected: trying,
      thumb: HamaItemThumb(
        look: slot == HamaSlot.outfit
            ? HamaItemLook.basicOutfit
            : HamaItemLook.basicBackground,
      ),
      name: slot == HamaSlot.outfit ? '흰 티셔츠' : '기본',
      status: equipped ? '착용 중' : '보유 중',
      strongStatus: trying,
      onTap: _busy ? null : () => _tapBasic(slot),
    );
  }

  // 아이템 카드 (110x124, 둥글기 18)
  Widget _card({
    required bool selected,
    required Widget thumb,
    required String name,
    required String status,
    required bool strongStatus,
    bool owned = false, // 산 아이템: 썸네일 오른쪽 위 체크 배지 (피그마 "badge/보유")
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
            Stack(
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
                // 썸네일(90x56) 안 왼쪽 68, 위 4
                if (owned)
                  Positioned(
                    right: 4,
                    top: 4,
                    child: SvgPicture.asset(
                      'assets/icons/badge_owned.svg',
                      width: 18,
                      height: 18,
                    ),
                  ),
              ],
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
              maxLines: 1, // 피그마 whitespace-nowrap
              softWrap: false,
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

  // 아래 고정: 안내줄("구매 후 남는 코인 C 129" 또는 안내 문구) + 큰 버튼 (피그마 top 728 / 757)
  // onTap 이 null 이면 버튼을 막아요 (코인 부족)
  Widget _bottomBar({
    required String text,
    required VoidCallback? onTap,
    bool showCoin = false, // "구매하기" 버튼만 글자 앞에 코인 (퀴즈 버튼엔 없어요)
    String? notice,
    Color noticeColor = AppColors.textSecondary,
    int? left,
  }) {
    final enabled = onTap != null && !_busy;
    final noticeStyle = AppTextStyles.noto(
      13,
      FontWeight.w500,
      color: AppColors.textSecondary,
      lineHeight: 18,
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 11, // 안내줄 아래(746) ~ 버튼 위(757)
        children: [
          if (left != null)
            Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 4,
              children: [
                Text('구매 후 남는 코인', style: noticeStyle),
                _coin(14, 8),
                Text(
                  '$left',
                  style: AppTextStyles.noto(
                    13,
                    FontWeight.w700,
                    lineHeight: 18,
                  ),
                ),
              ],
            )
          else if (notice != null)
            Text(notice, style: noticeStyle.copyWith(color: noticeColor)),
          Semantics(
            button: true,
            enabled: enabled,
            child: GestureDetector(
              onTap: enabled ? onTap : null,
              child: Container(
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: enabled ? AppColors.blue : AppColors.blueDisabled,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 6,
                  children: [
                    if (showCoin) _coin(18, 11),
                    Text(
                      text,
                      style: AppTextStyles.noto(
                        16,
                        FontWeight.w700,
                        color: AppColors.textOnButton,
                        lineHeight: 22,
                      ),
                    ),
                  ],
                ),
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
