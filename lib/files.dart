import 'dart:convert';

import 'package:file_picker/file_picker.dart';

/// Lets the user save a text file (export). Returns false if cancelled.
Future<bool> saveTextFile(String fileName, String content, String mime) async {
  final uri = await FilePicker.saveFile(
    fileName: fileName,
    bytes: utf8.encode(content),
    mimeType: mime,
    dialogTitle: 'Save $fileName',
  );
  return uri != null;
}

/// Lets the user pick a text file (import). Returns null if cancelled.
Future<String?> pickTextFile(List<String> extensions) async {
  final f = await FilePicker.pickFile(
    type: FileType.custom,
    allowedExtensions: extensions,
  );
  if (f == null) return null;
  return utf8.decode(await f.readAsBytes(), allowMalformed: true);
}
