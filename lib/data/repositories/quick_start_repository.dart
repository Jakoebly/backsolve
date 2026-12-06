import 'package:backsolve_domain/backsolve_domain.dart';
import 'package:drift/drift.dart';

import '../database/app_database.dart';

/// The only read/write path for the `quick_starts` table: the saved
/// settings of the Mixed session and Weak spots quick starts (user request,
/// 2026-12-01). Every public signature uses domain types.
class QuickStartRepository {
  QuickStartRepository(this._db);

  final AppDatabase _db;

  /// The settings of every quick start in [QuickStartSettings.kinds]; one
  /// never saved has [QuickStartSettings.defaults]. Emits again whenever
  /// settings are saved.
  Stream<Map<PresetKind, QuickStartSettings>> watchAll() =>
      _db.select(_db.quickStarts).watch().map((rows) {
        final saved = {for (final row in rows) row.presetKind: _toDomain(row)};
        return {
          for (final kind in QuickStartSettings.kinds)
            kind: saved[kind] ?? QuickStartSettings.defaults,
        };
      });

  /// Saves [settings] for the quick start [kind], replacing earlier ones.
  ///
  /// Throws an [ArgumentError] for a kind outside
  /// [QuickStartSettings.kinds]: a category or custom session has no saved
  /// settings.
  Future<void> save(PresetKind kind, QuickStartSettings settings) async {
    if (!QuickStartSettings.kinds.contains(kind)) {
      throw ArgumentError.value(kind, 'kind', 'has no saved settings');
    }
    await _db
        .into(_db.quickStarts)
        .insertOnConflictUpdate(
          QuickStartsCompanion.insert(
            presetKind: kind,
            sessionType: settings.type,
            difficultyLevel: Value(settings.fixedLevel?.number),
            answerMode: settings.answerMode,
          ),
        );
  }

  static QuickStartSettings _toDomain(QuickStartRow row) {
    final level = row.difficultyLevel;
    return QuickStartSettings(
      type: row.sessionType,
      fixedLevel: level == null ? null : DifficultyLevel.fromNumber(level),
      answerMode: row.answerMode,
    );
  }
}
