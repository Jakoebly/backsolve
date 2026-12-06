import 'package:backsolve_domain/backsolve_domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'category_providers.dart';
import 'database_providers.dart';

/// Which Session Setup entry point a preset describes: the `mode` query
/// parameter plus the `category` id when [kind] is [PresetKind.category].
/// A record, so it has value equality and can key the Riverpod families
/// (contracts/repositories.md "Riverpod wiring").
typedef PresetKey = ({PresetKind kind, String? categoryId});

/// The saved settings of the Mixed session and Weak spots quick starts
/// (user request, 2026-12-01); [QuickStartSettings.defaults] until saved.
final quickStartSettingsProvider =
    StreamProvider<Map<PresetKind, QuickStartSettings>>(
      (ref) => ref.watch(quickStartRepositoryProvider).watchAll(),
    );

/// The [SessionPreset] for a [PresetKey] — title, category set and default
/// configuration — derived from the stored categories (FR-019, data-model.md
/// "SessionPreset"). Loading until the categories have emitted; an unknown
/// category id is an [AsyncError] rather than a crash.
///
/// The Mixed session and Weak spots quick starts configure their session
/// with their saved settings ([quickStartSettingsProvider]), so they also
/// wait for those; every other preset uses the defaults.
final sessionPresetProvider =
    Provider.family<AsyncValue<SessionPreset>, PresetKey>((ref, key) {
      // The weak spots preset covers only the three weakest categories
      // (FR-024); every other kind starts from the whole list. Both carry
      // the same loading and error states, since the weakest are derived
      // from the categories.
      final categories = key.kind == PresetKind.weakest
          ? ref.watch(weakestCategoriesProvider)
          : ref.watch(categoriesProvider);
      final saved = QuickStartSettings.kinds.contains(key.kind)
          ? ref.watch(quickStartSettingsProvider)
          : const AsyncValue<Map<PresetKind, QuickStartSettings>>.data({});
      for (final source in [categories, saved]) {
        if (source.hasError) {
          return AsyncValue.error(source.error!, source.stackTrace!);
        }
      }
      if (!categories.hasValue || !saved.hasValue) {
        return const AsyncValue.loading();
      }
      final settings =
          saved.requireValue[key.kind] ?? QuickStartSettings.defaults;
      try {
        return AsyncValue.data(
          _presetFor(key, categories.requireValue, settings),
        );
      } catch (error, stackTrace) {
        return AsyncValue.error(error, stackTrace);
      }
    });

/// Builds the preset from [categories] (already in display order) — the
/// stored categories, or the weakest ones for [PresetKind.weakest] — with
/// [settings] for the Mixed session and Weak spots quick starts.
SessionPreset _presetFor(
  PresetKey key,
  List<Category> categories,
  QuickStartSettings settings,
) {
  switch (key.kind) {
    case PresetKind.category:
      final category = categories
          .where((category) => category.id == key.categoryId)
          .firstOrNull;
      if (category == null) {
        throw ArgumentError.value(
          key.categoryId,
          'categoryId',
          'not a stored category',
        );
      }
      return SessionPreset(
        kind: key.kind,
        title: category.name,
        categoryIds: [category.id],
        defaultConfig: SessionConfig.defaultsFor(
          categoryIds: [category.id],
          startLevel: category.level,
          presetKind: key.kind,
        ),
      );

    // Every category, at the user's overall level (FR-035).
    case PresetKind.all:
      return _mixedPreset(
        key.kind,
        'All categories',
        categories,
        overallLevel(categories),
        settings,
      );

    // The three weakest, at the rounded mean of *their* levels (FR-022,
    // FR-024).
    case PresetKind.weakest:
      return _mixedPreset(
        key.kind,
        'Weakest categories',
        categories,
        startLevelFor(categories),
        settings,
      );

    // No categories yet, so no default configuration (FR-020).
    case PresetKind.custom:
      return SessionPreset(
        kind: key.kind,
        title: 'Custom session',
        categoryIds: const [],
        defaultConfig: null,
      );
  }
}

/// A preset over all of [categories] with the quick start's [settings];
/// adaptive starts at [startLevel].
SessionPreset _mixedPreset(
  PresetKind kind,
  String title,
  List<Category> categories,
  DifficultyLevel startLevel,
  QuickStartSettings settings,
) {
  final ids = [for (final category in categories) category.id];
  return SessionPreset(
    kind: kind,
    title: title,
    categoryIds: ids,
    defaultConfig: settings.configFor(
      categoryIds: ids,
      startLevel: startLevel,
      presetKind: kind,
    ),
  );
}
