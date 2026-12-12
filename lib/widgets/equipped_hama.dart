import 'package:flutter/material.dart';
import '../services/equipped_hama_service.dart';
import 'hama_layers.dart';

// 홈·마이페이지 하마: 꾸미기에서 입힌 모습 (안 입었으면 기본 하마)
// 옷 세트 위에 모자·안경·목 장식을 같이 겹쳐 보여 줘요
class EquippedHama extends StatelessWidget {
  const EquippedHama({
    super.key,
    this.width,
    this.height,
    this.flipDressed = false,
  });

  static const basic = 'assets/images/hama_mypage.png';

  final double? width;
  final double? height;

  // 꾸민 하마만 좌우 반전 (홈·마이페이지 카드: 사용자 요청, 기본 하마는 피그마 그대로)
  final bool flipDressed;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<HamaLook?>(
      valueListenable: EquippedHamaService.look,
      builder: (context, look, _) {
        if (look == null) {
          return Image.asset(
            basic,
            width: width,
            height: height,
            fit: BoxFit.contain,
          );
        }
        final dressed = LayeredHama(
          base: look.image,
          layers: look.layers,
          width: width,
          height: height,
        );
        return flipDressed
            ? Transform.flip(flipX: true, child: dressed)
            : dressed;
      },
    );
  }
}
