import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

import 'image_picker.dart';

Future<PickedImage?> pickImage() {
  final done = Completer<PickedImage?>();
  final input = web.HTMLInputElement()
    ..type = 'file'
    ..accept = 'image/jpeg,image/png,image/webp';
  input.onchange = (web.Event _) {
    final file = input.files?.item(0);
    if (file == null) return done.complete(null);
    file.arrayBuffer().toDart.then(
          (buffer) => done.complete(PickedImage(name: file.name, bytes: buffer.toDart.asUint8List(), mimeType: file.type)),
          onError: done.completeError,
        );
  }.toJS;
  input.oncancel = (web.Event _) {
    if (!done.isCompleted) done.complete(null);
  }.toJS;
  input.click();
  return done.future;
}
