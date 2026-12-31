import 'dart:io';

import 'package:backsolve/data/database/app_database.dart';
import 'package:backsolve_domain/backsolve_domain.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

/// Schema 3 retires Fractions to % and Estimation (2026-12-19). A database
/// left by schema 2 still has their rows; the upgrade moves their data to
/// Percentages and Multiplication and closes the gap in display order.
///
/// The schema 2 database is built in a temporary file with today's tables
/// (schema 3 changed no table) and marked as version 2, so reopening it
/// runs the upgrade exactly as on a phone.
void main() {
  /// The eight categories as schema 2 stored them, in their old order.
  const oldCategories = [
    ('percentages', 'Percentages'),
    ('multiplication', 'Multiplication'),
    ('division_ratios', 'Division & Ratios'),
    ('fractions_percent', 'Fractions to %'),
    ('growth_cagr', 'Growth & CAGR'),
    ('margins_breakeven', 'Margins & Breakeven'),
    ('big_numbers', 'Big Numbers'),
    ('estimation', 'Estimation'),
  ];

  late Directory dir;
  late File file;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('backsolve_migration_');
    file = File('${dir.path}/backsolve.sqlite');
  });

  tearDown(() => dir.deleteSync(recursive: true));

  /// Writes a schema 2 database: the eight categories, one session per
  /// category list in [sessionCategoryIds], and one question attempt on an
  /// Estimation session. Returns the session ids in the same order.
  Future<List<int>> writeSchema2(List<List<String>> sessionCategoryIds) async {
    final old = AppDatabase(NativeDatabase(file));
    for (final (order, (id, name)) in oldCategories.indexed) {
      await old
          .into(old.categories)
          .insert(
            CategoriesCompanion.insert(
              id: id,
              name: name,
              displayOrder: order,
              level: 3,
              accuracy: 70,
              avgAnswerSeconds: 6,
              levelHistory: const [],
            ),
          );
    }
    final ids = <int>[];
    for (final categoryIds in sessionCategoryIds) {
      ids.add(
        await old
            .into(old.sessions)
            .insert(
              SessionsCompanion.insert(
                startedAt: DateTime(2026, 12, 1, 9),
                sessionType: SessionType.timed,
                answerMode: AnswerMode.exact,
                presetKind: categoryIds.length == 1
                    ? PresetKind.category
                    : PresetKind.all,
                categoryIds: categoryIds,
              ),
            ),
      );
    }
    await old
        .into(old.questionAttempts)
        .insert(
          QuestionAttemptsCompanion.insert(
            sessionId: ids.first,
            categoryId: 'estimation',
            templateId: 'estimation.test',
            level: 3,
            questionText: '4,870 × 312',
            expectedAnswer: 1519440,
            isCorrect: true,
            answerSeconds: 5,
            answeredAt: DateTime(2026, 12, 1, 9, 1),
          ),
        );
    await old.customStatement('PRAGMA user_version = 2');
    await old.close();
    return ids;
  }

  test('the upgrade from schema 2 deletes Fractions to % and Estimation and '
      'leaves the registry categories in registry order', () async {
    await writeSchema2([
      ['estimation'],
    ]);

    final db = AppDatabase(NativeDatabase(file));
    addTearDown(db.close);
    final rows = await (db.select(
      db.categories,
    )..orderBy([(c) => OrderingTerm.asc(c.displayOrder)])).get();

    expect(
      [for (final row in rows) row.id],
      [for (final definition in categoryRegistry) definition.id],
    );
    expect(
      [for (final row in rows) row.displayOrder],
      [for (final definition in categoryRegistry) definition.displayOrder],
    );
    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.data.values.single, 3);
  });

  test('session category lists move to Percentages and Multiplication, '
      'without duplicates, and other sessions stay as they were', () async {
    final ids = await writeSchema2([
      ['estimation'],
      ['fractions_percent'],
      // A mixed session over all eight: the successors are already there.
      [for (final (id, _) in oldCategories) id],
      ['estimation', 'growth_cagr'],
      ['percentages'],
    ]);

    final db = AppDatabase(NativeDatabase(file));
    addTearDown(db.close);
    Future<List<String>> categoryIdsOf(int id) async => (await (db.select(
      db.sessions,
    )..where((s) => s.id.equals(id))).getSingle()).categoryIds;

    expect(await categoryIdsOf(ids[0]), ['multiplication']);
    expect(await categoryIdsOf(ids[1]), ['percentages']);
    expect(await categoryIdsOf(ids[2]), [
      'percentages',
      'multiplication',
      'division_ratios',
      'growth_cagr',
      'margins_breakeven',
      'big_numbers',
    ]);
    expect(await categoryIdsOf(ids[3]), ['multiplication', 'growth_cagr']);
    expect(await categoryIdsOf(ids[4]), ['percentages']);
  });

  test('question attempts on Estimation move to Multiplication and keep '
      'their session', () async {
    final ids = await writeSchema2([
      ['estimation'],
    ]);

    final db = AppDatabase(NativeDatabase(file));
    addTearDown(db.close);
    final attempt = await db.select(db.questionAttempts).getSingle();
    expect(attempt.categoryId, 'multiplication');
    expect(attempt.sessionId, ids.single);
  });

  test('a fresh database is created at schema 3 without the upgrade', () async {
    final db = AppDatabase(NativeDatabase(file));
    addTearDown(db.close);
    expect(await db.select(db.categories).get(), isEmpty);
    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.data.values.single, 3);
  });
}
