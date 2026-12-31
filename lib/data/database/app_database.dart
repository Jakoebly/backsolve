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
  /// (2026-12-01). 3: Fractions to % and Estimation removed (2026-12-19);
  /// no table changes, only data.
  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (m, from, to) async {
      if (from < 2) await m.createTable(quickStarts);
      if (from < 3) await _retireCategories();
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  /// The categories removed from the registry in schema 3, each mapped to
  /// the one that takes over its data: Fractions to % was folded into
  /// Percentages, and Estimation, planned as multiplication with large
  /// numbers, goes to Multiplication. Neither ever had questions, so only
  /// seeded rows and the category lists of mixed sessions refer to them.
  static const retiredCategories = {
    'fractions_percent': 'percentages',
    'estimation': 'multiplication',
  };

  /// Moves the [retiredCategories]' data to their successors and deletes
  /// their rows. Session category lists are rewritten in place (a
  /// successor already in a list is not added twice), question attempts
  /// are re-pointed, and the remaining categories take the registry's
  /// display order, so the Practice list has no gaps.
  Future<void> _retireCategories() async {
    for (final session in await select(sessions).get()) {
      if (!session.categoryIds.any(retiredCategories.containsKey)) continue;
      final remapped = <String>[];
      for (final id in session.categoryIds) {
        final kept = retiredCategories[id] ?? id;
        if (!remapped.contains(kept)) remapped.add(kept);
      }
      await (update(sessions)..where((s) => s.id.equals(session.id))).write(
        SessionsCompanion(categoryIds: Value(remapped)),
      );
    }
    for (final MapEntry(key: retired, value: successor)
        in retiredCategories.entries) {
      await (update(questionAttempts)
            ..where((a) => a.categoryId.equals(retired)))
          .write(QuestionAttemptsCompanion(categoryId: Value(successor)));
    }
    await (delete(
      categories,
    )..where((c) => c.id.isIn(retiredCategories.keys))).go();
    // In registry order, so each new value is already free: display orders
    // are unique.
    for (final definition in categoryRegistry) {
      await (update(
        categories,
      )..where((c) => c.id.equals(definition.id))).write(
        CategoriesCompanion(displayOrder: Value(definition.displayOrder)),
      );
    }
  }
}

/// Opens the on-device database (`backsolve.sqlite` in the app support
/// directory on Android and iOS — research.md R-12).
AppDatabase openAppDatabase() => AppDatabase(driftDatabase(name: 'backsolve'));
