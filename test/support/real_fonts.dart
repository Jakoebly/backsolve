import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Loads the real Roboto (every weight and style, as family `Roboto`) and
/// the Material icon font (as `MaterialIcons`) into the test binding.
///
/// `flutter test` otherwise renders text in a test font that is far wider
/// than Roboto and draws glyphs as boxes, so line counts and goldens would
/// show what no device ever sees. Both fonts ship inside the Flutter SDK
/// cache that holds the binary running the test
/// (`…/bin/cache/artifacts/material_fonts`).
///
/// Returns `false`, loading nothing, when the fonts are not found; callers
/// then skip with `markTestSkipped`. Call it from `setUpAll`.
Future<bool> loadRealFonts() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  final dir = materialFontsDir();
  if (dir == null) return false;

  final roboto = FontLoader('Roboto');
  for (final file in dir.listSync().whereType<File>()) {
    final name = file.uri.pathSegments.last.toLowerCase();
    if (name.startsWith('roboto-') && name.endsWith('.ttf')) {
      roboto.addFont(_bytes(file));
    }
  }
  await roboto.load();

  final icons = _firstExisting([
    File('${dir.path}/MaterialIcons-Regular.otf'),
    File('${dir.path}/materialicons-regular.otf'),
  ]);
  if (icons != null) {
    await (FontLoader('MaterialIcons')..addFont(_bytes(icons))).load();
  }
  return true;
}

/// The SDK's `material_fonts` folder, or `null` when it is not found. The
/// test binary sits at a different depth per platform, so walk up from it.
Directory? materialFontsDir() {
  var dir = File(Platform.resolvedExecutable).parent;
  for (var level = 0; level < 8; level++) {
    for (final candidate in [
      Directory('${dir.path}/artifacts/material_fonts'),
      Directory('${dir.path}/material_fonts'),
    ]) {
      if (File('${candidate.path}/roboto-regular.ttf').existsSync()) {
        return candidate;
      }
    }
    final parent = dir.parent;
    if (parent.path == dir.path) break;
    dir = parent;
  }
  return null;
}

File? _firstExisting(List<File> files) {
  for (final file in files) {
    if (file.existsSync()) return file;
  }
  return null;
}

/// Read synchronously: real async file I/O can stall inside a widget
/// test's fake-async zone.
Future<ByteData> _bytes(File file) =>
    Future.value(ByteData.view(file.readAsBytesSync().buffer));
