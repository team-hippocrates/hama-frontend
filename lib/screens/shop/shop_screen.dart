import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../models/sticker.dart';
import '../../services/shop_service.dart';
import '../../services/user_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/coin_badge.dart';
import 'hama_customize_view.dart';
import 'sticker_storage_screen.dart';
import 'widgets/purchase_dialog.dart';
import 'widgets/purchase_done_dialog.dart';
import 'widgets/sticker_card.dart';

// 똑똑 SHOP (피그마 "똑똑 SHOP - 스티커")
class ShopScreen extends StatefulWidget {
  const ShopScreen({super.key, this.initialStickers});

  // 미리보기·테스트용: 넣으면 서버에서 받지 않고 이 목록을 보여줘요
  final List<Sticker>? initialStickers;

  // 위 탭 (0 스티커, 1 하마 꾸미기) — 프로필 수정의 "하마 꾸미기"에서 1로 바꿔요
  static final tab = ValueNotifier<int>(0);

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  List<Sticker>? _stickers; // 불러오기 전엔 null
  String? _error;
  bool _buying = false;

  @override
  void initState() {
    super.initState();
    _stickers = widget.initialStickers;
    if (_stickers == null) _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final stickers = await ShopService.fetchStickers();
      if (!mounted) return;
      setState(() => _stickers = stickers);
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

  Future<void> _buy(Sticker sticker) async {
    if (_buying) return;
    final ok = await showPurchaseDialog(
      context,
      category: '스티커',
      name: sticker.name,
      imageUrl: sticker.imageUrl,
      coin: UserService.coin.value ?? 0,
      price: sticker.price,
      notice: '구매한 스티커는 보관함에 모여요.\n구매한 아이템은 환불할 수 없어요.',
    );
    if (ok != true || !mounted) return;

    setState(() => _buying = true);
    try {
      final result = await ShopService.purchaseSticker(sticker.id);
      if (!mounted) return;
      UserService.coin.value = result.balance; // 홈·마이페이지 코인도 같이 바뀌어요
      setState(() {
        _stickers = [
          for (final s in _stickers ?? const <Sticker>[])
            s.id == sticker.id ? s.copyWith(isOwned: true) : s,
        ];
      });
      setState(() => _buying = false);
      final openStorage = await showPurchaseDoneDialog(
        context,
        name: sticker.name,
        imageUrl: sticker.imageUrl,
        coinLeft: result.balance,
      );
      if (openStorage == true && mounted) _openStorage();
    } catch (e) {
      if (mounted) _showSnack(e.toString());
    } finally {
      if (mounted) setState(() => _buying = false);
    }
  }

  void _openStorage() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const StickerStorageScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: ShopScreen.tab,
      builder: (context, tab, _) =>
          tab == 1 ? HamaCustomizeView(header: _header()) : _stickerTab(),
    );
  }

  // 제목 + 보유 코인 + 스티커/하마 꾸미기 탭
  Widget _header() {
    // 피그마 기준 제목 줄은 위에서 60.5
    final top = math.max(60.5, MediaQuery.paddingOf(context).top + 12);

    return Padding(
      padding: EdgeInsets.only(top: top),
      child: Column(
        children: [
          Row(
            children: [
              Text('똑똑 SHOP', style: AppTextStyles.jua(30)),
              const Spacer(),
              ValueListenableBuilder(
                valueListenable: UserService.coin,
                builder: (context, coin, _) => CoinBadge(
                  coin: coin,
                  height: 39,
                  padding: const EdgeInsets.only(left: 10, right: 14),
                  textStyle: AppTextStyles.jua(18),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18.5),
          _tabs(),
        ],
      ),
    );
  }

  Widget _stickerTab() {
    return RefreshIndicator(
      onRefresh: () => Future.wait([_load(), UserService.refresh()]),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        children: [
          _header(),
          const SizedBox(height: 14),
          // 안내 + 보관함
          Row(
            children: [
              Expanded(
                child: Text(
                  '모든 스티커 30코인 · 여러 번 살 수 있어요',
                  style: AppTextStyles.noto(
                    13,
                    FontWeight.w700,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              GestureDetector(
                onTap: _openStorage,
                child: Text(
                  '보관함',
                  style: AppTextStyles.noto(
                    13,
                    FontWeight.w700,
                    color: AppColors.blueDeep,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _body(),
        ],
      ),
    );
  }

  // 스티커 / 하마 꾸미기 탭 (54 높이, 선택된 칸은 흰색)
  Widget _tabs() {
    Widget tab(String text, {required bool selected, VoidCallback? onTap}) {
      return Expanded(
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            height: 44,
            alignment: Alignment.center,
            decoration: selected
                ? BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x141E2A38),
                        blurRadius: 4,
                        offset: Offset(0, 2),
                      ),
                    ],
                  )
                : null,
            child: Text(
              text,
              style: AppTextStyles.noto(
                15,
                FontWeight.w700,
                color: selected
                    ? AppColors.textPrimary
                    : AppColors.textSecondary,
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      height: 54,
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: AppColors.chip,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          tab(
            '스티커',
            selected: ShopScreen.tab.value == 0,
            onTap: () => ShopScreen.tab.value = 0,
          ),
          tab(
            '하마 꾸미기',
            selected: ShopScreen.tab.value == 1,
            onTap: () => ShopScreen.tab.value = 1,
          ),
        ],
      ),
    );
  }

  Widget _body() {
    final stickers = _stickers;
    if (_error != null && stickers == null) {
      return Padding(
        padding: const EdgeInsets.only(top: 60),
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
    if (stickers == null) {
      return const Padding(
        padding: EdgeInsets.only(top: 80),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (stickers.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(top: 60),
        child: Text(
          '지금은 판매 중인 스티커가 없어요',
          textAlign: TextAlign.center,
          style: AppTextStyles.subtitle,
        ),
      );
    }

    // 두 줄씩 (카드 사이 10)
    return Column(
      spacing: 10,
      children: [
        for (var row = 0; row < stickers.length; row += 2)
          Row(
            spacing: 10,
            children: [
              for (var col = 0; col < 2; col++)
                Expanded(
                  child: row + col < stickers.length
                      ? StickerCard(
                          sticker: stickers[row + col],
                          // 피그마처럼 노랑·하늘이 체크무늬로 번갈아요
                          imageBackground: (row ~/ 2 + col).isEven
                              ? AppColors.yellow
                              : AppColors.blueLight,
                          onBuy: _buying
                              ? null
                              : () => _buy(stickers[row + col]),
                        )
                      : const SizedBox.shrink(),
                ),
            ],
          ),
      ],
    );
  }
}
