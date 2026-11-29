import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

import 'image_picker.dart';

Future<PickedImage?> pickImage() async => (await _pick(multiple: false)).firstOrNull;

Future<List<PickedImage>> pickImages() => _pick(multiple: true);

Future<List<PickedImage>> _pick({required bool multiple}) {
  final done = Completer<List<PickedImage>>();
  final input = web.HTMLInputElement()
    ..type = 'file'
    ..multiple = multiple
    ..accept = 'image/jpeg,image/png,image/webp';
  input.onchange = (web.Event _) {
    final files = input.files;
    if (files == null) return done.complete(const []);
    Future.wait([
      for (var i = 0; i < files.length; i++)
        files.item(i)!.arrayBuffer().toDart.then(
              (buffer) => PickedImage(name: files.item(i)!.name, bytes: buffer.toDart.asUint8List(), mimeType: files.item(i)!.type),
            ),
    ]).then(done.complete, onError: done.completeError);
  }.toJS;
  input.oncancel = (web.Event _) {
    if (!done.isCompleted) done.complete(const []);
  }.toJS;
  input.click();
  return done.future;
}
