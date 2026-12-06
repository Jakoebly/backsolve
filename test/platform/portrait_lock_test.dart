import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The app is portrait-only on every screen (user request, 2026-12-01): it
/// is used with one hand, and rotating broke the layouts. The lock sits in
/// the native files, so the launch screen never rotates either, and in
/// `main()` through `SystemChrome`.
void main() {
  test('Android: the one activity is locked to portrait', () {
    final manifest = File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsStringSync();
    final activities = RegExp(
      r'<activity\b[^>]*>',
    ).allMatches(manifest).map((m) => m.group(0)!).toList();
    expect(activities, hasLength(1));
    expect(activities.single, contains('android:screenOrientation="portrait"'));
  });

  test('iOS: iPhone and iPad list portrait only; the iPad opts out of '
      'multitasking, which would require every orientation', () {
    final plist = File('ios/Runner/Info.plist').readAsStringSync();
    for (final key in [
      'UISupportedInterfaceOrientations',
      r'UISupportedInterfaceOrientations~ipad',
    ]) {
      final entry = RegExp(
        '<key>${RegExp.escape(key)}</key>\\s*<array>(.*?)</array>',
        dotAll: true,
      ).firstMatch(plist);
      expect(entry, isNotNull, reason: key);
      final orientations = RegExp(
        '<string>(.*?)</string>',
      ).allMatches(entry!.group(1)!).map((m) => m.group(1)).toList();
      expect(orientations, ['UIInterfaceOrientationPortrait'], reason: key);
    }
    expect(
      plist,
      matches(RegExp(r'<key>UIRequiresFullScreen</key>\s*<true/>')),
    );
  });

  test('main() asks for portrait up before the first frame', () {
    final main = File('lib/main.dart').readAsStringSync();
    expect(
      main,
      contains(
        'SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp])',
      ),
    );
    expect(
      main.indexOf('setPreferredOrientations'),
      lessThan(main.indexOf('runApp(')),
    );
  });
}
