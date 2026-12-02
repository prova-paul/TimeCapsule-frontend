import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

import 'image_picker.dart';

final _picker = ImagePicker();

// requestFullMetadata: false keeps the system photo picker, so no library permission is asked for.
Future<PickedImage?> pickImage() async {
  final file = await _picker.pickImage(source: ImageSource.gallery, requestFullMetadata: false);
  return file == null ? null : _read(file);
}

Future<List<PickedImage>> pickImages() async =>
    Future.wait((await _picker.pickMultiImage(requestFullMetadata: false)).map(_read));

/// iOS re-encodes HEIC to JPEG in the plugin; the type comes from the bytes, not the file name.
Future<PickedImage> _read(XFile file) async {
  final bytes = await file.readAsBytes();
  return PickedImage(name: file.name, bytes: bytes, mimeType: imageTypeOf(bytes));
}

String imageTypeOf(Uint8List b) {
  bool at(int i, List<int> sig) => b.length >= i + sig.length && [for (var j = 0; j < sig.length; j++) b[i + j]].join() == sig.join();
  if (at(0, [0xFF, 0xD8, 0xFF])) return 'image/jpeg';
  if (at(0, [0x89, 0x50, 0x4E, 0x47])) return 'image/png';
  if (at(0, 'RIFF'.codeUnits) && at(8, 'WEBP'.codeUnits)) return 'image/webp';
  return 'application/octet-stream'; // rejected before upload as the wrong type
}
