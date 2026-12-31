import 'package:backsolve_domain/backsolve_domain.dart';
import 'package:test/test.dart';

void main() {
  group('categoryRegistry', () {
    const expectedIds = [
      'percentages',
      'multiplication',
      'division_ratios',
      'growth_cagr',
      'margins_breakeven',
      'big_numbers',
    ];

    // FR-017's names without Fractions to % and Estimation (removed
    // 2026-12-19), in Practice order.
    const expectedNames = [
      'Percentages',
      'Multiplication',
      'Division & Ratios',
      'Growth & CAGR',
      'Margins & Breakeven',
      'Big Numbers',
    ];

    test('has exactly the six categories in Practice order', () {
      expect(categoryRegistry, hasLength(6));
      expect(categoryRegistry.map((d) => d.id).toList(), expectedIds);
      expect(categoryRegistry.map((d) => d.name).toList(), expectedNames);
    });

    test('ids are unique snake_case', () {
      final ids = categoryRegistry.map((d) => d.id).toList();
      expect(ids.toSet(), hasLength(ids.length));
      final snakeCase = RegExp(r'^[a-z][a-z0-9_]*$');
      for (final id in ids) {
        expect(id, matches(snakeCase), reason: '"$id" is not snake_case');
        expect(CategoryDefinition.isSnakeCase(id), isTrue);
      }
    });

    test('displayOrder equals the index in the registry', () {
      for (var i = 0; i < categoryRegistry.length; i++) {
        expect(
          categoryRegistry[i].displayOrder,
          i,
          reason: '${categoryRegistry[i].id} is at index $i',
        );
      }
    });

    test('is unmodifiable', () {
      expect(
        () => categoryRegistry.add(
          const CategoryDefinition(id: 'x', name: 'X', displayOrder: 8),
        ),
        throwsUnsupportedError,
      );
    });
  });

  group('content', () {
    test('exactly Percentages, Growth & CAGR and Margins & Breakeven have '
        'content (FR-002)', () {
      expect(
        [
          for (final d in categoryRegistry)
            if (d.hasContent) d.id,
        ],
        ['percentages', 'growth_cagr', 'margins_breakeven'],
      );
    });

    test('template ids are unique and prefixed with their category id', () {
      final ids = <String>[];
      for (final category in categoryRegistry) {
        for (final template in category.templates) {
          expect(
            template.id,
            startsWith('${category.id}.'),
            reason: '${template.id} is registered on ${category.id}',
          );
          ids.add(template.id);
        }
      }
      expect(ids.toSet(), hasLength(ids.length), reason: 'duplicate ids');
    });

    test('every category has no templates or at least one at each level', () {
      for (final category in categoryRegistry) {
        if (!category.hasContent) continue;
        for (final level in DifficultyLevel.values) {
          expect(
            category.templatesAt(level),
            isNotEmpty,
            reason: '${category.id} has no template at $level',
          );
        }
      }
    });
  });

  group('contentCategoryIds', () {
    test('keeps the given order', () {
      expect(
        contentCategoryIds(['margins_breakeven', 'percentages', 'growth_cagr']),
        ['margins_breakeven', 'percentages', 'growth_cagr'],
      );
    });

    test('drops unknown ids and ids without content', () {
      expect(
        contentCategoryIds([
          'multiplication',
          'growth_cagr',
          'nope',
          '',
          'big_numbers',
          'percentages',
        ]),
        ['growth_cagr', 'percentages'],
      );
      expect(contentCategoryIds(['big_numbers', 'nope']), isEmpty);
      expect(contentCategoryIds(const []), isEmpty);
    });
  });

  group('hasAnyContent', () {
    test('is true when any id names a category with content', () {
      expect(hasAnyContent(['multiplication', 'margins_breakeven']), isTrue);
      expect(hasAnyContent(['percentages']), isTrue);
    });

    test('is false for no ids, unknown ids or content-less categories', () {
      expect(hasAnyContent(const []), isFalse);
      expect(hasAnyContent(['nope']), isFalse);
      expect(
        hasAnyContent(['multiplication', 'division_ratios', 'big_numbers']),
        isFalse,
      );
    });
  });

  group('findCategoryDefinition', () {
    test('returns the definition for a known id', () {
      expect(findCategoryDefinition('percentages')?.name, 'Percentages');
      expect(
        findCategoryDefinition('margins_breakeven')?.name,
        'Margins & Breakeven',
      );
    });

    test('returns null for an unknown id', () {
      expect(findCategoryDefinition('nope'), isNull);
      expect(findCategoryDefinition(''), isNull);
    });

    test('returns null for the removed Fractions to % and Estimation', () {
      expect(findCategoryDefinition('fractions_percent'), isNull);
      expect(findCategoryDefinition('estimation'), isNull);
    });
  });
}
