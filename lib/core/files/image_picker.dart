import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../errors/app_error.dart';
import 'image_picker_native.dart' if (dart.library.js_interop) 'image_picker_web.dart' as impl;

class PickedImage {
  const PickedImage({required this.name, required this.bytes, required this.mimeType});

  final String name;
  final Uint8List bytes;
  final String mimeType;
}

const maxImageBytes = 10 * 1024 * 1024;
const _allowed = {'image/jpeg', 'image/png', 'image/webp'};

/// The per-file reason shown before uploading; the API checks again by content.
FileRejectedError? imageRejection(PickedImage image) => !_allowed.contains(image.mimeType)
    ? const FileRejectedError(FileRejectReason.wrongType)
    : image.bytes.length > maxImageBytes
        ? const FileRejectedError(FileRejectReason.tooLarge)
        : null;

/// Opens the browser's file chooser or the phone's photo picker; null when cancelled.
final imagePickerProvider = Provider<Future<PickedImage?> Function()>((ref) => impl.pickImage);

/// Several files at once; empty when cancelled.
final imagesPickerProvider = Provider<Future<List<PickedImage>> Function()>((ref) => impl.pickImages);
