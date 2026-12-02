import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:time_capsule/core/files/image_picker_native.dart';

/// Phone pickers rarely give a MIME type, so the type comes from the file's first bytes.
void main() {
  Uint8List bytes(List<int> head) => Uint8List.fromList([...head, ...List.filled(16, 0)]);

  test('JPEG, PNG and WebP are recognised by their bytes, whatever the name says', () {
    expect(imageTypeOf(bytes([0xFF, 0xD8, 0xFF, 0xE0])), 'image/jpeg');
    expect(imageTypeOf(bytes([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])), 'image/png');
    expect(imageTypeOf(bytes([...'RIFF'.codeUnits, 1, 2, 3, 4, ...'WEBP'.codeUnits])), 'image/webp');
  });

  test('HEIC left as HEIC (some Android galleries) is not passed off as an allowed type', () {
    expect(imageTypeOf(bytes([0, 0, 0, 0x18, ...'ftypheic'.codeUnits])), 'application/octet-stream');
    expect(imageTypeOf(Uint8List(0)), 'application/octet-stream');
  });
}
