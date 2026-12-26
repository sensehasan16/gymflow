import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

Future<String> saveCardPng(Uint8List bytes, String fileName) async {
  final dir = await getApplicationDocumentsDirectory();
  final outPath = '${dir.path}/$fileName';
  final file = File(outPath);
  await file.writeAsBytes(bytes);
  return fileName;
}
