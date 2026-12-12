import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../models/hama_item.dart';
import '../services/equipped_hama_service.dart';
import '../theme/app_colors.dart';
import 'hama_layers.dart';

// 하마 꾸미기 아이템 그림
// 서버 image_url 은 아직 임시 주소라서, 아이템 이름을 보고 레포 assets 그림을 찾아 써요
class HamaItemLook {
  const HamaItemLook({
    required this.keywords,
    this.art,
    this.artSize = const Size(40, 52),
    this.thumbImage,
    this.hama,
    this.hamaSize = const Size(158, 202),
    this.hamaTop = 37,
    this.hamaFit = BoxFit.contain,
    this.layer,
  });

  final List<String> keywords; // 이름에 이 글자가 있으면 이 그림
  final String? art; // 카드 썸네일 SVG (피그마 "art")
  final Size artSize; // 썸네일 크기 (피그마 그대로)
  final String? thumbImage; // SVG 대신 그림 썸네일 (옷 세트)
  final String? hama; // 아이템을 입은 하마 통그림 (없으면 기본 하마)
  final Size hamaSize; // 미리보기 카드 안 하마 크기
  final double hamaTop; // 미리보기 카드 안 하마 위치 (카드 위에서부터)
  final BoxFit hamaFit; // 피그마 object-cover / object-contain
  // 옷 입은 하마 위에 겹칠 장신구 레이어 이름 (hama_layers.dart, 없으면 겹치지 못해요)
  final String? layer;

  static const _glasses = Size(70, 26);
  static const _hat = Size(70, 44);
  static const _bg = Size(70, 44);

  // 모자·목 장식 하마는 피그마에서 카드 가운데 + 15~15.5 에 놓여 있어요 (256 카드 기준 top 42~45)
  static final _looks = [
    // 모자 (1182:2335 마술사 모자, 1278:3492 밀짚모자, 1278:3565 왕관)
    HamaItemLook(
      keywords: ['마술사', 'magic'],
      art: 'assets/icons/item_magic_hat.svg',
      artSize: _hat,
      hama: 'assets/images/hama_custom_magic_hat.png',
      layer: 'magic_hat',
      hamaSize: Size(154, 197),
      hamaTop: 45,
      hamaFit: BoxFit.cover,
    ),
    HamaItemLook(
      keywords: ['밀짚', 'straw'],
      art: 'assets/icons/item_straw_hat.svg',
      artSize: _hat,
      hama: 'assets/images/hama_custom_straw_hat.png',
      layer: 'straw_hat',
      hamaSize: Size(154, 197),
      hamaTop: 45,
      hamaFit: BoxFit.cover,
    ),
    HamaItemLook(
      keywords: ['왕관', 'crown'],
      art: 'assets/icons/item_crown.svg',
      artSize: _hat,
      hama: 'assets/images/hama_custom_crown.png',
      layer: 'crown',
      hamaSize: Size(158, 197),
      hamaTop: 45,
      hamaFit: BoxFit.cover,
    ),
    // 안경 (1286:2441 둥근 안경, 1275:3060 선글라스, 1182:2495 하트 안경)
    HamaItemLook(
      keywords: ['둥근', 'round'],
      art: 'assets/icons/item_round_glasses.svg',
      artSize: _glasses,
      hama: 'assets/images/hama_custom_round_glasses.png',
      layer: 'round_glasses',
      hamaTop: 42,
      hamaFit: BoxFit.cover,
    ),
    HamaItemLook(
      keywords: ['선글라스', 'sunglass'],
      art: 'assets/icons/item_sunglasses.svg',
      artSize: _glasses,
      hama: 'assets/images/hama_custom_sunglasses.png',
      layer: 'sunglasses',
      hamaTop: 42,
    ),
    HamaItemLook(
      keywords: ['하트', 'heart'],
      art: 'assets/icons/item_heart_glasses.svg',
      artSize: _glasses,
      hama: 'assets/images/hama_custom_heart_glasses.png',
      layer: 'heart_glasses',
      hamaTop: 42,
    ),
    // 목 장식 (953:2428 나비넥타이, 1275:3292 노란 스카프, 1275:3372 진주 목걸이)
    HamaItemLook(
      keywords: ['나비', 'bow'],
      art: 'assets/icons/item_bowtie.svg',
      artSize: Size(70, 37.333),
      hama: 'assets/images/hama_custom_bowtie.png',
      layer: 'bowtie',
      hamaSize: Size(166, 202),
      hamaTop: 42,
      hamaFit: BoxFit.cover,
    ),
    HamaItemLook(
      keywords: ['스카프', 'scarf'],
      art: 'assets/icons/item_scarf.svg',
      artSize: Size(70, 40),
      hama: 'assets/images/hama_custom_scarf.png',
      layer: 'scarf',
      hamaSize: Size(174, 202),
      hamaTop: 42,
      hamaFit: BoxFit.cover,
    ),
    HamaItemLook(
      keywords: ['진주', 'pearl'],
      art: 'assets/icons/item_pearl.svg',
      artSize: Size(70, 30),
      hama: 'assets/images/hama_custom_pearl.png',
      layer: 'pearl',
      hamaSize: Size(174, 202),
      hamaTop: 42,
      hamaFit: BoxFit.cover,
    ),
    // 배경 (953:2538 밤하늘, 1286:2657 벚꽃)
    HamaItemLook(
      keywords: ['밤하늘', 'night'],
      art: 'assets/icons/item_bg_night.svg',
      artSize: _bg,
    ),
    HamaItemLook(
      keywords: ['벚꽃', 'cherry'],
      art: 'assets/icons/item_bg_cherry.svg',
      artSize: _bg,
    ),
    // 옷 세트 (1293:2441 ~ 1293:4723): 썸네일 70x44, 미리보기 하마 128x173
    for (final (i, name) in _outfitNames.indexed.skip(1))
      HamaItemLook(
        keywords: [name],
        thumbImage: _outfitThumbOf(i),
        artSize: _outfitThumbSize,
        hama: _outfitHamaOf(i),
        // 10번 카라 티셔츠만 피그마에서 4 아래(37)에 놓여 있어요
        hamaTop: name == '카라 티셔츠' ? 37 : 33,
      ),
  ];

  // 피그마 옷 세트 순서 (outfit-thumb-01 ~ 15, 1번 흰 티셔츠는 기본 옷)
  static const _outfitNames = [
    '흰 티셔츠',
    '노란 티셔츠',
    '하늘 티셔츠',
    '분홍 티셔츠',
    '별 티셔츠',
    '화이트 셔츠',
    '줄무늬 셔츠',
    '니트 조끼',
    '곰돌이 조끼',
    '카라 티셔츠',
    '세일러복',
    '카디건 스커트',
    '하늘 원피스',
    '꽃무늬 원피스',
    '데님 멜빵',
  ];
  static const _outfitThumbSize = Size(70, 44);
  static String _num(int i) => '${i + 1}'.padLeft(2, '0');
  static String _outfitThumbOf(int i) =>
      'assets/images/outfit_thumb_${_num(i)}.png';
  static String _outfitHamaOf(int i) =>
      'assets/images/hama_outfit_${_num(i)}.png';
  static const _outfitThumb = 'assets/images/outfit_thumb_01.png';

  // 기본 배경 카드 (서버 상품이 아니라 앱이 늘 보여줘요)
  static const basicBackground = HamaItemLook(
    keywords: [],
    art: 'assets/icons/item_bg_basic.svg',
    artSize: _bg,
  );

  // 기본 옷 "흰 티셔츠" 카드 (처음부터 가지고 있어요, 피그마 1293:2441)
  static const basicOutfit = HamaItemLook(
    keywords: [],
    thumbImage: _outfitThumb,
    artSize: _outfitThumbSize,
    hama: 'assets/images/hama_outfit_01.png',
    hamaTop: 33,
  );

  static HamaItemLook? of(HamaItem item) {
    final key = '${item.name} ${item.imageUrl.toLowerCase()}';
    for (final look in _looks) {
      if (look.keywords.any(key.contains)) return look;
    }
    return null;
  }
}

// 카드 썸네일 (맞는 그림이 없으면 빈 그림 아이콘)
class HamaItemThumb extends StatelessWidget {
  const HamaItemThumb({super.key, required this.look, this.scale = 1});

  final HamaItemLook? look;
  final double scale; // 구매 팝업처럼 크게 보여줄 때

  @override
  Widget build(BuildContext context) {
    final look = this.look;
    if (look == null) {
      return const Icon(
        Icons.image_not_supported_outlined,
        color: AppColors.textHint,
      );
    }
    final width = look.artSize.width * scale;
    final height = look.artSize.height * scale;
    final art = look.art;
    if (art == null) {
      return Image.asset(
        look.thumbImage ?? HamaItemLook._outfitThumb,
        width: width,
        height: height,
        fit: BoxFit.contain,
      );
    }
    return SvgPicture.asset(art, width: width, height: height);
  }
}

// 미리보기 카드 속 하마 + 배경 (피그마 "Background" 350x256 / 옷 세트 탭은 350x212)
class HamaPreviewScene extends StatelessWidget {
  const HamaPreviewScene({
    super.key,
    this.look,
    this.wearing,
    this.background,
    this.outfit,
    this.showOutfit = false,
  });

  // 입어 보는 전체 모습 (옷 + 장신구). 장신구를 겹쳐야 하면 홈·마이페이지와 같은 그림으로 보여줘요
  final HamaLook? look;
  final HamaItem? wearing; // 하마 그림에 보여줄 아이템 (모자·안경·목 장식 중 하나)
  final HamaItem? background; // null 이면 기본 노랑 배경
  final HamaItem? outfit; // 입어 보는 옷 (null 이면 기본 흰 티셔츠)
  final bool showOutfit; // 옷 세트 탭에선 옷 입은 하마를 보여줘요

  static const _night = ['밤하늘', 'night'];
  static const _cherry = ['벚꽃', 'cherry'];

  bool _bgIs(List<String> keywords) {
    final bg = background;
    if (bg == null) return false;
    final key = '${bg.name} ${bg.imageUrl.toLowerCase()}';
    return keywords.any(key.contains);
  }

  @override
  Widget build(BuildContext context) {
    final night = _bgIs(_night);
    final cherry = _bgIs(_cherry);

    return Stack(
      clipBehavior: Clip.none,
      children: [
        // 배경 색 (밤하늘 953:2578, 벚꽃 1286:2659)
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: night || cherry ? null : AppColors.yellow,
              gradient: night
                  ? const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFF2B3A67), Color(0xFF5A6FA8)],
                    )
                  : cherry
                  ? const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFFFDE7EF), Color(0xFFF8C9DA)],
                    )
                  : null,
            ),
          ),
        ),
        // 왼쪽 아래 큰 동그라미
        Positioned(
          left: -40,
          bottom: -60,
          child: Opacity(
            opacity: 0.45,
            child: Container(
              width: 200,
              height: 200,
              decoration: BoxDecoration(
                color: night
                    ? const Color(0x1FFFFFFF)
                    : (cherry ? const Color(0x8CFFFFFF) : Colors.white),
                shape: BoxShape.circle,
              ),
            ),
          ),
        ),
        if (night) ...[
          Positioned.fill(
            child: SvgPicture.asset(
              'assets/icons/deco_stars.svg',
              fit: BoxFit.fill,
            ),
          ),
          Positioned(
            left: 232,
            top: 64,
            child: SvgPicture.asset(
              'assets/icons/deco_moon.svg',
              width: 40,
              height: 40,
            ),
          ),
        ],
        // 벚꽃 꽃잎 (피그마 "Deco - petals" 1286:2788, 350x256)
        if (cherry)
          Positioned(
            left: 0,
            top: 0,
            width: 350,
            height: 256,
            child: Image.asset('assets/images/deco_petals.png'),
          ),
        _hama(),
      ],
    );
  }

  Widget _hama() {
    // 옷 위에 장신구를 겹친 모습 (홈·마이페이지와 같은 그림)
    final l = this.look;
    if (l != null && l.layers.isNotEmpty) {
      return _place(
        top: showOutfit ? 14 : 24,
        size: showOutfit ? const Size(150, 190) : const Size(170, 222),
        child: LayeredHama(base: l.image, layers: l.layers),
      );
    }
    // 옷 세트 탭 (1293:2441 ~ 4723): 옷 입은 하마 128x173, 위에서 33 (object-cover)
    // 모자·안경·목 장식 탭에서도 장신구 없이 옷만 입었으면 옷 입은 하마
    if (showOutfit || (wearing == null && outfit != null)) {
      final item = outfit;
      final look =
          (item == null ? null : HamaItemLook.of(item)) ??
          HamaItemLook.basicOutfit;
      return _place(
        top: look.hamaTop,
        size: const Size(128, 173),
        child: Image.asset(
          look.hama ?? 'assets/images/hama_outfit_01.png',
          fit: BoxFit.cover,
        ),
      );
    }

    final item = wearing;
    final look = item == null ? null : HamaItemLook.of(item);
    final hama = look?.hama;
    if (look != null && hama != null) {
      return _place(
        top: look.hamaTop,
        size: look.hamaSize,
        child: Image.asset(hama, fit: look.hamaFit),
      );
    }
    // 기본 하마 (배경 953:2588 등: 158x202, 위에서 37)
    return _place(
      top: 37,
      size: const Size(158, 202),
      child: Image.asset(
        'assets/images/hama_custom_base.png',
        fit: BoxFit.contain,
      ),
    );
  }

  Widget _place({
    required double top,
    required Size size,
    required Widget child,
  }) {
    return Align(
      alignment: Alignment.topCenter,
      child: Padding(
        padding: EdgeInsets.only(top: top),
        child: SizedBox(width: size.width, height: size.height, child: child),
      ),
    );
  }
}
