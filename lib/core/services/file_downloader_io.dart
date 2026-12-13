import 'dart:io';
import 'dart:typed_data';

Future<String> downloadFileBytes({
  required Uint8List bytes,
  required String fileName,
  required String mimeType,
}) async {
  final safeName = fileName.replaceAll(RegExp(r'[<>:"/\\|?*]'), '_');
  Directory targetDir = Directory.systemTemp;
  final home =
      Platform.environment['USERPROFILE'] ?? Platform.environment['HOME'];
  if (home != null && home.isNotEmpty) {
    final downloads = Directory('$home${Platform.pathSeparator}Downloads');
    if (await downloads.exists()) {
      targetDir = downloads;
    }
  }

  final filePath = '${targetDir.path}${Platform.pathSeparator}$safeName';
  final file = File(filePath);
  await file.writeAsBytes(bytes, flush: true);
  return file.path;
}
