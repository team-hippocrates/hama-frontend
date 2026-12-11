import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_hama/widgets/sticker_image.dart';

void main() {
  test('보내기용 흰 테두리 스티커 그림이 4개 모두 있어요', () {
    for (final name in ['쿠키먹는 하마', '이해 안 되는 하마', '졸린 하마', '하트 하마']) {
      final asset = StickerImage.shareAssetFor(name, '');
      expect(asset, startsWith('assets/images/sticker_share_'), reason: name);
      expect(File(asset!).existsSync(), isTrue, reason: asset);
    }
  });
}
