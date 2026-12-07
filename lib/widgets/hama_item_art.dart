import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../models/hama_item.dart';
import '../theme/app_colors.dart';

// 하마 꾸미기 아이템 그림
// 서버 image_url 은 아직 임시 주소라서, 아이템 이름을 보고 레포 assets 그림을 찾아 써요
class HamaItemLook {
  const HamaItemLook({
    required this.keywords,
    required this.art,
    required this.artSize,
    this.hama,
    this.hamaTop = 37,
    this.hamaCover = false,
  });

  final List<String> keywords; // 이름에 이 글자가 있으면 이 그림
  final String art; // 카드 썸네일 (피그마 "art")
  final Size artSize; // 썸네일 크기 (피그마 그대로)
  final String? hama; // 아이템을 입은 하마 통그림 (없으면 기본 하마 위에 썸네일을 얹어요)
  final double hamaTop; // 미리보기 카드 안 하마 위치
  final bool hamaCover; // 피그마에서 object-cover 로 놓인 그림

  static const _glasses = Size(70, 26);
  static const _hat = Size(70, 44);
  static const _bg = Size(70, 44);

  static const _looks = [
    // 모자 (피그마 "똑똑 SHOP - 하마 꾸미기 (모자)" 1182:2335)
    HamaItemLook(
      keywords: ['마술사', 'magic'],
      art: 'assets/icons/item_magic_hat.svg',
      artSize: _hat,
      hama: 'assets/images/hama_custom_magic_hat.png',
      hamaCover: true,
    ),
    HamaItemLook(
      keywords: ['밀짚', 'straw'],
      art: 'assets/icons/item_straw_hat.svg',
      artSize: _hat,
    ),
    HamaItemLook(
      keywords: ['왕관', 'crown'],
      art: 'assets/icons/item_crown.svg',
      artSize: _hat,
    ),
    // 안경 (954:2328, 1028:2493, 1182:2495)
    HamaItemLook(
      keywords: ['둥근', 'round'],
      art: 'assets/icons/item_round_glasses.svg',
      artSize: _glasses,
      hama: 'assets/images/hama_custom_round_glasses.png',
    ),
    HamaItemLook(
      keywords: ['선글라스', 'sunglass'],
      art: 'assets/icons/item_sunglasses.svg',
      artSize: _glasses,
      hama: 'assets/images/hama_custom_sunglasses.png',
    ),
    HamaItemLook(
      keywords: ['하트', 'heart'],
      art: 'assets/icons/item_heart_glasses.svg',
      artSize: _glasses,
      hama: 'assets/images/hama_custom_heart_glasses.png',
    ),
    // 목 장식 (953:2428)
    HamaItemLook(
      keywords: ['나비', 'bow'],
      art: 'assets/icons/item_bowtie.svg',
      artSize: Size(70, 37.333),
      hama: 'assets/images/hama_custom_bowtie.png',
      hamaTop: 47, // 피그마: 카드 가운데 + 20
      hamaCover: true,
    ),
    HamaItemLook(
      keywords: ['스카프', 'scarf'],
      art: 'assets/icons/item_scarf.svg',
      artSize: Size(70, 40),
    ),
    HamaItemLook(
      keywords: ['진주', 'pearl'],
      art: 'assets/icons/item_pearl.svg',
      artSize: Size(70, 30),
    ),
    // 배경 (953:2538)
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
  ];

  // 기본 배경 카드 (서버 상품이 아니라 앱이 늘 보여줘요)
  static const basicBackground = HamaItemLook(
    keywords: [],
    art: 'assets/icons/item_bg_basic.svg',
    artSize: _bg,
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
    return SvgPicture.asset(
      look.art,
      width: look.artSize.width * scale,
      height: look.artSize.height * scale,
    );
  }
}

// 미리보기 카드 속 하마 + 배경 (피그마 "Background" 350x256, 하마 158x202)
class HamaPreviewScene extends StatelessWidget {
  const HamaPreviewScene({super.key, this.wearing, this.background});

  final HamaItem? wearing; // 하마 그림에 보여줄 아이템 (모자·안경·목 장식 중 하나)
  final HamaItem? background; // null 이면 기본 노랑 배경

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
        // 배경 색
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: night
                  ? null
                  // 벚꽃 미리보기는 피그마에 없어서 썸네일 분홍색을 써요
                  : (cherry ? const Color(0xFFFCE4EC) : AppColors.yellow),
              gradient: night
                  ? const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFF2B3A67), Color(0xFF5A6FA8)],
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
                color: night ? const Color(0x1FFFFFFF) : Colors.white,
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
        // 하마
        Align(
          alignment: Alignment.topCenter,
          child: Padding(
            padding: EdgeInsets.only(
              top: _look?.hama != null ? _look!.hamaTop : 37,
            ),
            child: SizedBox(width: 158, height: 202, child: _hama()),
          ),
        ),
      ],
    );
  }

  HamaItemLook? get _look {
    final item = wearing;
    return item == null ? null : HamaItemLook.of(item);
  }

  Widget _hama() {
    final look = _look;
    final hama = look?.hama;
    if (hama != null) {
      return Image.asset(
        hama,
        fit: look!.hamaCover ? BoxFit.cover : BoxFit.contain,
      );
    }
    final base = Image.asset(
      'assets/images/hama_custom_base.png',
      fit: BoxFit.contain,
    );
    final item = wearing;
    if (look == null || item == null) return base;

    // 통그림이 아직 없는 아이템은 기본 하마 위에 썸네일을 얹어요
    final (left, top, width) = switch (item.slot) {
      HamaSlot.hat => (44.0, -4.0, 70.0),
      HamaSlot.glasses => (37.0, 31.0, 84.0),
      _ => (49.0, 92.0, 60.0),
    };
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(child: base),
        Positioned(
          left: left,
          top: top,
          width: width,
          child: SvgPicture.asset(look.art, width: width),
        ),
      ],
    );
  }
}
