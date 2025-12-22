import 'dart:io';

/// Write bytes to a temporary file and return its absolute path.
Future<String> saveBytesToTempFile(List<int> bytes, String filename) async {
  final dir = Directory.systemTemp;
  final file = File('${dir.path}/$filename');
  await file.writeAsBytes(bytes);
  return file.path;
}
