import 'package:flutter/material.dart';
import '../services/equipped_hama_service.dart';

// 홈·마이페이지 하마: 꾸미기에서 입힌 모습 (안 입었으면 기본 하마)
class EquippedHama extends StatelessWidget {
  const EquippedHama({super.key, this.width, this.height});

  static const basic = 'assets/images/hama_mypage.png';

  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String?>(
      valueListenable: EquippedHamaService.image,
      builder: (context, image, _) => Image.asset(
        image ?? basic,
        width: width,
        height: height,
        fit: BoxFit.contain,
      ),
    );
  }
}
