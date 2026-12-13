import 'dart:typed_data';

import 'file_downloader_io.dart'
    if (dart.library.js_interop) 'file_downloader_web.dart' as impl;

/// Saves/triggers download of [bytes] on Web (browser download) or IO platforms (Downloads folder).
Future<String> downloadFileBytes({
  required Uint8List bytes,
  required String fileName,
  required String mimeType,
}) {
  return impl.downloadFileBytes(
    bytes: bytes,
    fileName: fileName,
    mimeType: mimeType,
  );
}
