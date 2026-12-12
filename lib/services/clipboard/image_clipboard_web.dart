import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';
import 'package:web/web.dart' as web;

// PNG 그림을 브라우저 클립보드에 넣어요 (실패하면 false)
Future<bool> copyPngToClipboard(Uint8List bytes) async {
  try {
    final blob = web.Blob(
      [bytes.toJS].toJS,
      web.BlobPropertyBag(type: 'image/png'),
    );
    final items = JSObject()..setProperty('image/png'.toJS, blob);
    await web.window.navigator.clipboard
        .write([web.ClipboardItem(items)].toJS)
        .toDart;
    return true;
  } catch (_) {
    return false;
  }
}

// PNG 파일로 내려받아요 (투명 배경 그대로, 카카오톡 채팅창에 끌어다 놓으면 돼요)
bool downloadPng(Uint8List bytes, String fileName) {
  try {
    final blob = web.Blob(
      [bytes.toJS].toJS,
      web.BlobPropertyBag(type: 'image/png'),
    );
    final url = web.URL.createObjectURL(blob);
    final link = web.HTMLAnchorElement()
      ..href = url
      ..download = fileName;
    web.document.body?.append(link);
    link.click();
    link.remove();
    web.URL.revokeObjectURL(url);
    return true;
  } catch (_) {
    return false;
  }
}
