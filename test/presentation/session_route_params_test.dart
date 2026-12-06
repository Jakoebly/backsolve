import 'package:backsolve/presentation/navigation/app_routes.dart';
import 'package:backsolve/presentation/navigation/session_route_params.dart';
import 'package:backsolve_domain/backsolve_domain.dart';
import 'package:flutter_test/flutter_test.dart';

/// A valid query to break one value at a time.
Map<String, String> _valid() => {
  SessionParams.type: 'fixedSet',
  SessionParams.difficulty: 'adaptive',
  SessionParams.level: '3',
  SessionParams.answers: 'estimation',
  SessionParams.categories: 'percentages,growth_cagr',
  SessionParams.preset: 'custom',
};

Map<String, String> _with(String key, String value) => _valid()..[key] = value;

Map<String, String> _without(String key) => _valid()..remove(key);

void main() {
  test('encode writes the documented keys and values', () {
    final config = SessionConfig(
      type: SessionType.fixedSet,
      difficulty: const AdaptiveDifficultySetting(DifficultyLevel.l3),
      answerMode: AnswerMode.estimation,
      categoryIds: const ['percentages', 'growth_cagr'],
      presetKind: PresetKind.custom,
    );
    expect(SessionRouteParams.encode(config), _valid());
    expect(
      SessionRouteParams.encode(
        SessionConfig(
          type: SessionType.timed,
          difficulty: const FixedDifficultySetting(DifficultyLevel.l5),
          answerMode: AnswerMode.exact,
          categoryIds: const ['margins_breakeven'],
          presetKind: PresetKind.category,
        ),
      ),
      {
        'type': 'timed',
        'difficulty': 'fixed',
        'level': '5',
        'answers': 'exact',
        'categories': 'margins_breakeven',
        'preset': 'category',
      },
    );
  });

  group('round trip', () {
    final categoryLists = [
      ['percentages'],
      ['big_numbers'], // registered, no content: valid in the route
      ['percentages', 'growth_cagr', 'margins_breakeven'],
      [for (final c in categoryRegistry) c.id],
    ];
    var i = 0;
    for (final type in SessionType.values) {
      for (final adaptive in [true, false]) {
        for (final answerMode in AnswerMode.values) {
          for (final presetKind in PresetKind.values) {
            final level = DifficultyLevel.values[i % 5];
            final categoryIds = categoryLists[i % categoryLists.length];
            i++;
            final config = SessionConfig(
              type: type,
              difficulty: adaptive
                  ? AdaptiveDifficultySetting(level)
                  : FixedDifficultySetting(level),
              answerMode: answerMode,
              categoryIds: categoryIds,
              presetKind: presetKind,
            );
            test('$config', () {
              final query = SessionRouteParams.encode(config);
              expect(SessionRouteParams.decode(query), config);
            });
          }
        }
      }
    }

    test('every level survives', () {
      for (final level in DifficultyLevel.values) {
        final config = SessionConfig.defaultsFor(
          categoryIds: const ['percentages'],
          startLevel: level,
          presetKind: PresetKind.category,
        );
        expect(
          SessionRouteParams.decode(SessionRouteParams.encode(config)),
          config,
        );
      }
    });
  });

  test('the valid fixture decodes, and extra keys are ignored', () {
    expect(SessionRouteParams.decode(_valid()), isNotNull);
    expect(SessionRouteParams.decode(_with('extra', 'x')), isNotNull);
  });

  group('decode returns null for', () {
    final cases = <String, Map<String, String>>{
      'an empty query': {},
      for (final key in _valid().keys) 'a missing $key': _without(key),
      'an unknown type': _with(SessionParams.type, 'Timed'),
      'a type of another enum': _with(SessionParams.type, 'fixed'),
      'an unknown difficulty': _with(SessionParams.difficulty, 'Adaptive'),
      'an empty difficulty': _with(SessionParams.difficulty, ''),
      'level 0': _with(SessionParams.level, '0'),
      'level 6': _with(SessionParams.level, '6'),
      'a padded level': _with(SessionParams.level, '04'),
      'a spaced level': _with(SessionParams.level, ' 4'),
      'a decimal level': _with(SessionParams.level, '4.0'),
      'a negative level': _with(SessionParams.level, '-1'),
      'a non-numeric level': _with(SessionParams.level, 'four'),
      'an unknown answer mode': _with(SessionParams.answers, 'exactly'),
      'an unknown preset': _with(SessionParams.preset, 'mixed'),
      'no categories': _with(SessionParams.categories, ''),
      'an unregistered category': _with(SessionParams.categories, 'nope'),
      'one unregistered among valid ones': _with(
        SessionParams.categories,
        'percentages,nope',
      ),
      'a repeated category': _with(
        SessionParams.categories,
        'percentages,percentages',
      ),
      'categories out of display order': _with(
        SessionParams.categories,
        'growth_cagr,percentages',
      ),
      'a trailing comma': _with(SessionParams.categories, 'percentages,'),
      'a leading comma': _with(SessionParams.categories, ',percentages'),
      'a spaced id': _with(
        SessionParams.categories,
        'percentages, growth_cagr',
      ),
    };
    for (final MapEntry(key: name, value: query) in cases.entries) {
      test(name, () => expect(SessionRouteParams.decode(query), isNull));
    }
  });
}
