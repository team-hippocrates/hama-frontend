import 'dart:typed_data';

// 앱(안드로이드·iOS)에서는 쓰지 않아요 → 공유 창을 써요
Future<bool> copyPngToClipboard(Uint8List bytes) async => false;

bool downloadPng(Uint8List bytes, String fileName) => false;
