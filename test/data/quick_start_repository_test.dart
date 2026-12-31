import 'package:backsolve/data/database/app_database.dart';
import 'package:backsolve/data/repositories/quick_start_repository.dart';
import 'package:backsolve_domain/backsolve_domain.dart';
import 'package:drift/drift.dart' show Variable;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

/// The saved quick start settings (user request, 2026-12-01; schema
/// version 2).
void main() {
  late AppDatabase db;
  late QuickStartRepository repository;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repository = QuickStartRepository(db);
  });

  tearDown(() => db.close());

  const fixedSet = QuickStartSettings(
    type: SessionType.fixedSet,
    fixedLevel: DifficultyLevel.l2,
    answerMode: AnswerMode.estimation,
  );
  const open = QuickStartSettings(
    type: SessionType.open,
    fixedLevel: null,
    answerMode: AnswerMode.exact,
  );

  test('both quick starts have the defaults until saved', () async {
    expect(await repository.watchAll().first, {
      PresetKind.all: QuickStartSettings.defaults,
      PresetKind.weakest: QuickStartSettings.defaults,
    });
  });

  test('saving stores one quick start, keeps the other, and replaces an '
      'earlier save', () async {
    await repository.save(PresetKind.all, fixedSet);
    expect(await repository.watchAll().first, {
      PresetKind.all: fixedSet,
      PresetKind.weakest: QuickStartSettings.defaults,
    });

    await repository.save(PresetKind.all, open);
    await repository.save(PresetKind.weakest, fixedSet);
    expect(await repository.watchAll().first, {
      PresetKind.all: open,
      PresetKind.weakest: fixedSet,
    });
  });

  test('the stream emits again after a save', () async {
    final emissions = repository.watchAll().take(2).toList();
    await pumpEventQueue();
    await repository.save(PresetKind.weakest, open);
    expect((await emissions).last[PresetKind.weakest], open);
  });

  test('a category or custom session has no saved settings', () {
    expect(
      () => repository.save(PresetKind.category, open),
      throwsArgumentError,
    );
    expect(() => repository.save(PresetKind.custom, open), throwsArgumentError);
  });

  test('upgrading a version 1 database adds the table and keeps the data', () {
    return () async {
      // The version 1 schema: everything this version creates except the
      // quick start table.
      final schema = await db
          .customSelect(
            "SELECT sql FROM sqlite_master WHERE sql IS NOT NULL "
            "AND name NOT LIKE 'sqlite_%' AND name != 'quick_starts' "
            "ORDER BY type DESC",
          )
          .map((row) => row.read<String>('sql'))
          .get();
      expect(schema, isNotEmpty);

      final old = AppDatabase(
        NativeDatabase.memory(
          setup: (raw) {
            for (final statement in schema) {
              raw.execute(statement);
            }
            raw.execute(
              "INSERT INTO categories (id, name, display_order, level, "
              "accuracy, avg_answer_seconds, level_history) VALUES "
              "('percentages', 'Percentages', 0, 3, 50, 5, '[]')",
            );
            raw.userVersion = 1;
          },
        ),
      );
      addTearDown(old.close);

      await QuickStartRepository(old).save(PresetKind.all, fixedSet);
      expect(
        (await QuickStartRepository(old).watchAll().first)[PresetKind.all],
        fixedSet,
      );
      final kept = await old
          .customSelect(
            'SELECT COUNT(*) AS n FROM categories WHERE id = ?',
            variables: [Variable.withString('percentages')],
          )
          .getSingle();
      expect(kept.read<int>('n'), 1);
      final version = await old.customSelect('PRAGMA user_version').getSingle();
      expect(version.read<int>('user_version'), old.schemaVersion);
    }();
  });
}
