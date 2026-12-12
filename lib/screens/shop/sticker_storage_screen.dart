import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../models/sticker.dart';
import '../../services/shop_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/sub_page_header.dart';
import 'widgets/owned_sticker_card.dart';
import 'widgets/sticker_share_dialog.dart';

enum _Sort { recent, count, name }

// 스티커 보관함 (피그마 "마이페이지 - 스티커 보관함")
class StickerStorageScreen extends StatefulWidget {
  const StickerStorageScreen({super.key, this.onGoShop, this.initialStickers});

  // "샵 가기"를 누르면 이 화면을 닫고 부르는 함수 (마이페이지에서 열면 샵 탭으로 옮겨요)
  // 비어 있으면 그냥 닫아요 (샵에서 열었을 때)
  final VoidCallback? onGoShop;

  // 미리보기·테스트용: 넣으면 서버에서 받지 않고 이 목록을 보여줘요
  final List<OwnedSticker>? initialStickers;

  @override
  State<StickerStorageScreen> createState() => _StickerStorageScreenState();
}

class _StickerStorageScreenState extends State<StickerStorageScreen> {
  List<OwnedSticker>? _stickers; // 불러오기 전엔 null
  String? _error;
  _Sort _sort = _Sort.recent;

  @override
  void initState() {
    super.initState();
    _stickers = widget.initialStickers;
    if (_stickers == null) _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final stickers = await ShopService.fetchMyStickers();
      if (!mounted) return;
      setState(() => _stickers = stickers);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    }
  }

  void _goShop() {
    Navigator.of(context).pop();
    widget.onGoShop?.call();
  }

  List<OwnedSticker> get _sorted {
    final list = [...?_stickers];
    switch (_sort) {
      case _Sort.recent:
        list.sort((a, b) => b.lastPurchasedAt.compareTo(a.lastPurchasedAt));
      case _Sort.count:
        list.sort((a, b) {
          final byCount = b.count.compareTo(a.count);
          return byCount != 0
              ? byCount
              : b.lastPurchasedAt.compareTo(a.lastPurchasedAt);
        });
      case _Sort.name:
        list.sort((a, b) => a.name.compareTo(b.name));
    }
    return list;
  }

  // 다 불러왔는데 스티커가 하나도 없을 때 (피그마 "마이페이지 - 스티커 보관함 (비어 있음)" 1186:2688)
  bool get _isEmpty => _stickers?.isEmpty ?? false;

  @override
  Widget build(BuildContext context) {
    // 피그마 기준 제목 줄은 위에서 65 (뒤로 가기 버튼은 68)
    final top = math.max(65.0, MediaQuery.paddingOf(context).top + 12);
    final bottom = math.max(32.0, MediaQuery.paddingOf(context).bottom + 12);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          Expanded(
            child: RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: EdgeInsets.fromLTRB(20, top, 20, 24),
                children: [
                  const SubPageHeader(title: '스티커 보관함'),
                  const SizedBox(height: 21),
                  _summary(),
                  // 비어 있으면 정렬 칩 없이 빈 화면 그림
                  if (_isEmpty) ...[
                    const SizedBox(height: 38),
                    _empty(),
                  ] else ...[
                    const SizedBox(height: 16),
                    _sortChips(),
                    const SizedBox(height: 16),
                    _body(),
                  ],
                ],
              ),
            ),
          ),
          // 샵에서 스티커 더 보기 (56 높이, 아래에 고정)
          // 비어 있으면 하늘색 "스티커 사러 가기"
          Padding(
            padding: EdgeInsets.fromLTRB(20, 12, 20, bottom),
            child: GestureDetector(
              onTap: _goShop,
              child: Container(
                height: 56,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _isEmpty ? AppColors.blue : AppColors.surface,
                  border: _isEmpty
                      ? null
                      : Border.all(color: AppColors.inputBorder),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Text(
                  _isEmpty ? '스티커 사러 가기' : '샵에서 스티커 더 보기',
                  style: AppTextStyles.noto(
                    16,
                    FontWeight.w700,
                    color: _isEmpty
                        ? AppColors.textOnButton
                        : AppColors.textPrimary,
                    lineHeight: 22,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 노란 요약 카드: "4종 · 6장" + 샵 가기
  Widget _summary() {
    final stickers = _stickers;
    final kinds = stickers?.length;
    final total = stickers?.fold<int>(0, (sum, s) => sum + s.count);

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 18, 18),
      decoration: BoxDecoration(
        color: AppColors.yellow,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        spacing: 12,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                Text(
                  '모은 스티커',
                  style: AppTextStyles.noto(
                    13,
                    FontWeight.w700,
                    color: AppColors.blueDeep,
                    lineHeight: 18,
                  ),
                ),
                Text(
                  kinds == null ? '-' : '$kinds종 · $total장',
                  style: AppTextStyles.jua(24, lineHeight: 30),
                ),
                Text(
                  _isEmpty ? '첫 스티커를 모아 보세요' : '같은 스티커도 여러 장 모을 수 있어요',
                  style: AppTextStyles.noto(
                    12,
                    FontWeight.w500,
                    color: AppColors.textSecondary,
                    lineHeight: 16,
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: _goShop,
            child: Container(
              padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 2,
                children: [
                  Text(
                    '샵 가기',
                    style: AppTextStyles.noto(
                      13,
                      FontWeight.w700,
                      lineHeight: 18,
                    ),
                  ),
                  SvgPicture.asset(
                    'assets/icons/ic_chevron_small.svg',
                    width: 14,
                    height: 14,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 최근 획득순 / 많이 모은 순 / 이름순
  Widget _sortChips() {
    Widget chip(String text, _Sort sort) {
      final selected = _sort == sort;
      return GestureDetector(
        onTap: () => setState(() => _sort = sort),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
          decoration: BoxDecoration(
            color: selected ? AppColors.textPrimary : AppColors.surface,
            border: selected ? null : Border.all(color: AppColors.border),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            text,
            style: AppTextStyles.noto(
              13,
              selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? Colors.white : AppColors.textSecondary,
              lineHeight: 18,
            ),
          ),
        ),
      );
    }

    return Row(
      spacing: 8,
      children: [
        chip('최근 획득순', _Sort.recent),
        chip('많이 모은 순', _Sort.count),
        chip('이름순', _Sort.name),
      ],
    );
  }

  // 빈 보관함: 하늘색 동그라미 위 하마 + 양옆 빈 스티커 칸 (200x170)
  Widget _empty() {
    Widget slot(double angle) => Transform.rotate(
      angle: angle,
      child: Container(
        width: 44,
        height: 52,
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border.all(color: const Color(0xFFC9DCEC), width: 2),
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );

    return Column(
      children: [
        SizedBox(
          width: 200,
          height: 170,
          child: Stack(
            children: [
              Positioned(
                left: 20,
                top: 5,
                child: Container(
                  width: 160,
                  height: 160,
                  decoration: const BoxDecoration(
                    color: AppColors.blueLight,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              Positioned(
                left: 35,
                top: 34.67,
                child: Image.asset('assets/images/hama_shrug.png', width: 130),
              ),
              Positioned(left: 4.9, top: 104.9, child: slot(-0.2094)), // -12도
              Positioned(left: 151.2, top: 107.4, child: slot(0.1745)), // 10도
            ],
          ),
        ),
        const SizedBox(height: 18),
        Text('아직 모은 스티커가 없어요', style: AppTextStyles.jua(22, lineHeight: 28)),
        const SizedBox(height: 10),
        Text(
          '샵에서 마음에 드는 하마 스티커를 골라 보세요.\n같은 스티커도 여러 장 모을 수 있어요.',
          textAlign: TextAlign.center,
          style: AppTextStyles.noto(
            14,
            FontWeight.w500,
            color: AppColors.textSecondary,
            lineHeight: 21,
          ),
        ),
      ],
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
    final sorted = _sorted;
    // 두 줄씩 (카드 사이 가로 10, 세로 10)
    return Column(
      spacing: 10,
      children: [
        for (var row = 0; row < sorted.length; row += 2)
          Row(
            spacing: 10,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var col = 0; col < 2; col++)
                Expanded(
                  child: row + col < sorted.length
                      ? _card(
                          sorted[row + col],
                          // 피그마처럼 노랑·하늘이 체크무늬로 번갈아요
                          (row ~/ 2 + col).isEven
                              ? AppColors.yellow
                              : AppColors.blueLight,
                        )
                      : const SizedBox.shrink(),
                ),
            ],
          ),
      ],
    );
  }

  // 누르면 크게 보기 + 보내기 (카카오톡 등, 사진에 저장)
  Widget _card(OwnedSticker sticker, Color background) {
    return Semantics(
      button: true,
      label: '${sticker.name} 보내기',
      child: GestureDetector(
        onTap: () => showStickerShareDialog(
          context,
          sticker: sticker,
          imageBackground: background,
        ),
        child: OwnedStickerCard(sticker: sticker, imageBackground: background),
      ),
    );
  }
}
