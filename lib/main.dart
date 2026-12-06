import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'data/database/app_database.dart';
import 'data/seed/seeder.dart';
import 'presentation/providers/database_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Portrait only, on every screen: the app is used with one hand
  // (user request, 2026-12-01). The Android manifest and the iOS
  // Info.plist lock it too, so the launch screen never rotates either.
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  final db = openAppDatabase();
  // Seed once, before the first frame, so Home and Practice are fully
  // populated on a fresh install (FR-029–FR-031, SC-001).
  await Seeder(db).seedIfEmpty();

  runApp(
    ProviderScope(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
      child: const BacksolveApp(),
    ),
  );
}
