import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

// 스티커 그림
// 서버 image_url 은 아직 가짜 주소(example.com)라서, 레포 assets 의 그림을 이름으로 찾아 보여줘요
// 맞는 그림이 없으면 빈 그림 아이콘을 보여줘요
class StickerImage extends StatelessWidget {
  const StickerImage({super.key, required this.name, required this.imageUrl});

  final String name;
  final String imageUrl;

  // 이름이나 주소에 이 글자가 들어 있으면 그 그림을 써요
  static const _assets = {
    'assets/images/sticker_cookie.png': ['쿠키', 'cookie'],
    'assets/images/sticker_confused.png': ['이해', 'confused'],
    'assets/images/sticker_sleepy.png': ['졸린', 'sleep'],
    'assets/images/sticker_heart.png': ['하트', 'heart'],
  };

  static String? assetFor(String name, String imageUrl) {
    final key = '$name ${imageUrl.toLowerCase()}';
    for (final entry in _assets.entries) {
      if (entry.value.any(key.contains)) return entry.key;
    }
    return null;
  }

  // 보낼 때 쓰는 그림: 240x240 정사각형에 바탕색까지 꽉 채운 하마 (tool/sticker_share.py 로 만들어요)
  // 카카오톡은 투명 배경을 흰색(저장)·검은색(PC 복사)으로 보여 줘서, 바탕까지 한 장으로 보내요
  static String? shareAssetFor(String name, String imageUrl) => assetFor(
    name,
    imageUrl,
  )?.replaceFirst('assets/images/sticker_', 'assets/images/sticker_share_');

  @override
  Widget build(BuildContext context) {
    final asset = assetFor(name, imageUrl);
    if (asset == null) {
      return const Center(
        child: Icon(
          Icons.image_not_supported_outlined,
          color: AppColors.textHint,
        ),
      );
    }
    return Image.asset(asset, fit: BoxFit.contain);
  }
}
