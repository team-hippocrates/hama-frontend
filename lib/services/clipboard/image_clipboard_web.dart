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
