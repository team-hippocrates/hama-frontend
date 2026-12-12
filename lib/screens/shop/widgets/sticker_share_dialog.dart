import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import '../../../models/sticker.dart';
import '../../../services/clipboard/image_clipboard.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../../../widgets/sticker_image.dart';

// PC 브라우저: 공유 창 대신 그림을 복사해서 카카오톡 채팅창에 Ctrl+V 로 붙여넣어요
bool get _copyMode =>
    kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.macOS ||
        defaultTargetPlatform == TargetPlatform.linux);

// 보관함 스티커 크게 보기 + 보내기 (폰: 카카오톡 등 공유 창·사진에 저장 / PC: 복사)
// 피그마에 이 팝업 디자인이 없어서 확인 팝업(1186:2465)과 같은 모양으로 맞췄어요
Future<void> showStickerShareDialog(
  BuildContext context, {
  required OwnedSticker sticker,
  required Color imageBackground,
}) {
  return showDialog<void>(
    context: context,
    barrierColor: const Color(0x6B1E2A38),
    builder: (context) => BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 2, sigmaY: 2),
      child: Dialog(
        backgroundColor: AppColors.surface,
        insetPadding: const EdgeInsets.symmetric(horizontal: 40),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: SizedBox(
          width: 310,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // 보내지는 그림 그대로 보여 줘요 (정사각형, 바탕색 꽉 채움)
                ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: SizedBox.square(
                    dimension: 184,
                    child: _preview(sticker, imageBackground),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  sticker.name,
                  style: AppTextStyles.jua(22, lineHeight: 29),
                ),
                const SizedBox(height: 8),
                Text(
                  _copyMode
                      ? '복사해서 카카오톡 채팅창에 붙여넣거나(Ctrl+V)\n저장한 파일을 채팅창에 끌어다 놓으세요!'
                      : '카카오톡으로 보내거나 사진에 저장해서\n이모티콘처럼 써 보세요!',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.noto(
                    13,
                    FontWeight.w500,
                    color: AppColors.textSecondary,
                    lineHeight: 19,
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  spacing: 8,
                  children: [
                    // PC: 저장하기 (PNG 파일) / 폰: 닫기
                    Expanded(
                      child: _button(
                        _copyMode ? '저장하기' : '닫기',
                        background: AppColors.surface,
                        border: AppColors.inputBorder,
                        color: AppColors.textPrimary,
                        onTap: () => _copyMode
                            ? _save(context, sticker)
                            : Navigator.of(context).pop(),
                      ),
                    ),
                    Expanded(
                      child: Builder(
                        builder: (buttonContext) => _button(
                          _copyMode ? '복사하기' : '보내기',
                          background: AppColors.blue,
                          color: AppColors.textOnButton,
                          onTap: () => _copyMode
                              ? _copy(buttonContext, sticker)
                              : _share(buttonContext, sticker),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

// 보내기용 그림이 없으면(모르는 스티커) 보관함 카드처럼 바탕 + 그림
Widget _preview(OwnedSticker sticker, Color background) {
  final asset = StickerImage.shareAssetFor(sticker.name, sticker.imageUrl);
  if (asset != null) return Image.asset(asset, fit: BoxFit.cover);
  return ColoredBox(
    color: background,
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: StickerImage(name: sticker.name, imageUrl: sticker.imageUrl),
    ),
  );
}

// PC 브라우저: 그림을 클립보드에 복사하고 팝업을 닫아요 (복사가 안 되면 공유 창 → 내려받기)
Future<void> _copy(BuildContext context, OwnedSticker sticker) async {
  final asset = StickerImage.shareAssetFor(sticker.name, sticker.imageUrl);
  if (asset == null) return;
  final navigator = Navigator.of(context);
  final messenger = ScaffoldMessenger.maybeOf(context);
  final data = await rootBundle.load(asset);
  final copied = await copyPngToClipboard(data.buffer.asUint8List());
  if (!copied) {
    if (context.mounted) await _share(context, sticker);
    return;
  }
  navigator.pop();
  messenger?.showSnackBar(
    const SnackBar(content: Text('복사했어요! 카카오톡 채팅창에서 Ctrl+V 로 붙여넣어 보내세요.')),
  );
}

// PC 브라우저: PNG 파일로 내려받아요 (카카오톡 채팅창에 끌어다 놓기)
Future<void> _save(BuildContext context, OwnedSticker sticker) async {
  final asset = StickerImage.shareAssetFor(sticker.name, sticker.imageUrl);
  if (asset == null) return;
  final navigator = Navigator.of(context);
  final messenger = ScaffoldMessenger.maybeOf(context);
  final data = await rootBundle.load(asset);
  final saved = downloadPng(data.buffer.asUint8List(), _fileName(sticker));
  navigator.pop();
  messenger?.showSnackBar(
    SnackBar(
      content: Text(
        saved
            ? '저장했어요! 내려받은 파일을 카카오톡 채팅창에 끌어다 놓아 보내세요.'
            : '저장하지 못했어요. 다시 시도해 주세요.',
      ),
    ),
  );
}

String _fileName(OwnedSticker sticker) =>
    '똑똑하마_${sticker.name.replaceAll(' ', '_')}.png';

// 스티커 그림을 폰 공유 창으로 보내요 (카카오톡, 사진에 저장 등)
// 웹에서 공유 창이 없으면 그림 파일로 내려받아요
Future<void> _share(BuildContext context, OwnedSticker sticker) async {
  final asset = StickerImage.shareAssetFor(sticker.name, sticker.imageUrl);
  if (asset == null) return;
  // 아이패드는 공유 창을 띄울 위치가 필요해요 (누른 버튼 자리)
  final box = context.findRenderObject() as RenderBox?;
  final origin = box == null ? null : box.localToGlobal(Offset.zero) & box.size;
  final messenger = ScaffoldMessenger.maybeOf(context);
  try {
    final data = await rootBundle.load(asset);
    final fileName = _fileName(sticker);
    await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile.fromData(
            data.buffer.asUint8List(),
            mimeType: 'image/png',
            name: fileName,
          ),
        ],
        fileNameOverrides: [fileName],
        downloadFallbackEnabled: true,
        sharePositionOrigin: origin,
      ),
    );
  } catch (e) {
    debugPrint('스티커 보내기 실패: $e');
    messenger?.showSnackBar(
      const SnackBar(content: Text('스티커를 보내지 못했어요. 다시 시도해 주세요.')),
    );
  }
}

Widget _button(
  String text, {
  required Color background,
  required Color color,
  Color? border,
  required VoidCallback onTap,
}) {
  return GestureDetector(
    onTap: onTap,
    child: Container(
      height: 50,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background,
        border: border == null ? null : Border.all(color: border),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        text,
        style: AppTextStyles.noto(
          16,
          FontWeight.w700,
          color: color,
          lineHeight: 22,
        ),
      ),
    ),
  );
}
