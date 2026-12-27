import 'dart:typed_data';

Future<String> saveAndShareBinaryFile({
  required Uint8List bytes,
  required String fileName,
  required String mimeType,
}) async {
  throw UnsupportedError('Platform tidak didukung untuk ekspor file.');
}
