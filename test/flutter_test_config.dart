import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Loads the bundled fonts so goldens show real glyphs. Goldens are Linux images (CI is the
/// reference); other systems render text slightly differently, so they skip the compare.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  const fonts = {
    'Lora': ['Lora-Regular.ttf', 'Lora-Medium.ttf', 'Lora-Italic.ttf'],
    'Inter': ['Inter-Regular.ttf', 'Inter-Medium.ttf', 'Inter-SemiBold.ttf'],
  };
  for (final MapEntry(key: family, value: files) in fonts.entries) {
    final loader = FontLoader(family);
    for (final f in files) {
      loader.addFont(rootBundle.load('assets/fonts/$f'));
    }
    await loader.load();
  }
  await (FontLoader('MaterialIcons')..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();

  if (goldenFileComparator case final LocalFileComparator base) {
    goldenFileComparator = Platform.isLinux || autoUpdateGoldenFiles ? base : _SkipComparator(base.basedir.resolve('golden_test.dart'));
  }
  await testMain();
}

class _SkipComparator extends LocalFileComparator {
  _SkipComparator(super.testFile);

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    debugPrint('Golden $golden not compared: goldens are checked on Linux (CI).');
    return true;
  }
}
