import 'package:backsolve_domain/backsolve_domain.dart';
import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'converters.dart';
import 'tables.dart';

part 'app_database.g.dart';

/// The single local SQLite database (Constitution II). Only files under
/// `lib/data/` may import this.
@DriftDatabase(tables: [Categories, Sessions, QuestionAttempts, QuickStarts])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  /// 1: categories, sessions, question attempts. 2: quick start settings
  /// (2026-12-01).
  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (m, from, to) async {
      if (from < 2) await m.createTable(quickStarts);
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}

/// Opens the on-device database (`backsolve.sqlite` in the app support
/// directory on Android and iOS — research.md R-12).
AppDatabase openAppDatabase() => AppDatabase(driftDatabase(name: 'backsolve'));
