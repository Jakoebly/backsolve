import 'package:backsolve_domain/backsolve_domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'category_providers.dart';
import 'database_providers.dart';
import 'session_preset_provider.dart';

/// What the user has chosen on Session Setup (FR-021–FR-023, FR-020).
final class SessionSetupState {
  const SessionSetupState({
    required this.type,
    required this.fixedLevel,
    required this.answerMode,
    required this.selectedCategoryIds,
    this.isStarting = false,
    this.isSaving = false,
  });

  final SessionType type;

  /// The fixed level, or `null` for adaptive difficulty.
  final DifficultyLevel? fixedLevel;

  final AnswerMode answerMode;

  /// Ids of the categories the session will cover, in display order.
  final List<String> selectedCategoryIds;

  /// True while `start()` is persisting the session.
  final bool isStarting;

  /// True while `saveQuickStart()` is storing the settings.
  final bool isSaving;

  bool get isAdaptive => fixedLevel == null;

  /// [fixedLevel] is a getter so that `fixedLevel: () => null` can clear
  /// it; omit it to keep the current value.
  SessionSetupState copyWith({
    SessionType? type,
    DifficultyLevel? Function()? fixedLevel,
    AnswerMode? answerMode,
    List<String>? selectedCategoryIds,
    bool? isStarting,
    bool? isSaving,
  }) {
    return SessionSetupState(
      type: type ?? this.type,
      fixedLevel: fixedLevel == null ? this.fixedLevel : fixedLevel(),
      answerMode: answerMode ?? this.answerMode,
      selectedCategoryIds: selectedCategoryIds ?? this.selectedCategoryIds,
      isStarting: isStarting ?? this.isStarting,
      isSaving: isSaving ?? this.isSaving,
    );
  }
}

/// The Session Setup selections for one preset, alive while the screen is
/// open: resume keeps the provider (and the selections); popping the route
/// disposes it, so the next open starts from the preset's configuration
/// again (FR-026, research.md R-11): the saved settings of a quick start,
/// the defaults otherwise.
///
/// For the Mixed session and Weak spots quick starts
/// ([QuickStartSettings.kinds]) the screen saves the selections
/// ([saveQuickStart]) instead of starting a session (user request,
/// 2026-12-01).
class SessionSetupController extends Notifier<SessionSetupState> {
  SessionSetupController(this.key);

  final PresetKey key;

  /// The preset's configuration over its categories: a quick start's saved
  /// settings, timed / adaptive / exact otherwise (spec Assumptions
  /// "Session Setup defaults") — and an empty selection for
  /// [PresetKind.custom], whose preset covers no category yet (FR-020).
  /// The preset is read, not watched, so a later category update never
  /// resets the selections.
  @override
  SessionSetupState build() {
    final preset = ref.read(sessionPresetProvider(key)).value;
    final config = preset?.defaultConfig;
    return SessionSetupState(
      type: config?.type ?? SessionType.timed,
      fixedLevel: switch (config?.difficulty) {
        FixedDifficultySetting(:final level) => level,
        _ => null,
      },
      answerMode: config?.answerMode ?? AnswerMode.exact,
      selectedCategoryIds: preset?.categoryIds ?? const [],
    );
  }

  /// Whether this preset saves its settings rather than starting: the
  /// Mixed session and Weak spots quick starts.
  bool get savesQuickStart => QuickStartSettings.kinds.contains(key.kind);

  /// The selections as a quick start's settings (no categories: the quick
  /// start derives its own).
  QuickStartSettings get quickStartSettings => QuickStartSettings(
    type: state.type,
    fixedLevel: state.fixedLevel,
    answerMode: state.answerMode,
  );

  /// Stores the selections as the quick start's settings; its card shows
  /// and starts them from then on. Only for [savesQuickStart] presets.
  Future<void> saveQuickStart() async {
    if (!savesQuickStart || state.isSaving) {
      throw StateError('Session Setup cannot save settings right now');
    }
    state = state.copyWith(isSaving: true);
    try {
      await ref
          .read(quickStartRepositoryProvider)
          .save(key.kind, quickStartSettings);
    } finally {
      if (ref.mounted) state = state.copyWith(isSaving: false);
    }
  }

  void setType(SessionType type) => state = state.copyWith(type: type);

  /// `null` selects adaptive difficulty (FR-022).
  void setDifficulty(DifficultyLevel? fixedLevel) =>
      state = state.copyWith(fixedLevel: () => fixedLevel);

  void setAnswerMode(AnswerMode answerMode) =>
      state = state.copyWith(answerMode: answerMode);

  /// Selects or deselects category [id] (FR-020). The selection is always
  /// kept in display order, so the started session lists its categories in
  /// the Practice grid's order (FR-025) whatever order they were tapped in.
  ///
  /// An id that is not a stored category cannot be selected; the picker
  /// only ever offers stored ones.
  void toggleCategory(String id) {
    final selected = state.selectedCategoryIds.toSet();
    // `remove` reports whether it was there, so one call decides both ways.
    if (!selected.remove(id)) selected.add(id);
    final categories = ref.read(categoriesProvider).value ?? const [];
    state = state.copyWith(
      selectedCategoryIds: [
        for (final category in categories)
          if (selected.contains(category.id)) category.id,
      ],
    );
  }

  /// The adaptive start level: the rounded mean level of the selected
  /// categories, or the overall level while nothing is selected (FR-022,
  /// FR-035; spec edge case "custom session with zero categories").
  DifficultyLevel get startLevel {
    final categories = ref.read(categoriesProvider).value ?? const [];
    final selected = categories.where(
      (category) => state.selectedCategoryIds.contains(category.id),
    );
    if (selected.isNotEmpty) return startLevelFor(selected);
    if (categories.isNotEmpty) return overallLevel(categories);
    // Unreachable through the screen: it only builds this controller once
    // the preset — and therefore the category list — has loaded.
    throw StateError('Session Setup needs the stored categories');
  }

  DifficultySetting get difficultySetting {
    final fixedLevel = state.fixedLevel;
    return fixedLevel == null
        ? AdaptiveDifficultySetting(startLevel)
        : FixedDifficultySetting(fixedLevel);
  }

  /// Start is enabled only with at least one category and no start in
  /// flight (FR-020).
  bool get canStart =>
      state.selectedCategoryIds.isNotEmpty && !state.isStarting;

  /// The session the current selections describe, with the preset's kind
  /// (FR-025): what [start] persists and the question screen runs.
  ///
  /// Throws an [AssertionError] (in debug) while no category is selected;
  /// check [canStart] first.
  SessionConfig get config => SessionConfig(
    type: state.type,
    difficulty: difficultySetting,
    answerMode: state.answerMode,
    categoryIds: state.selectedCategoryIds,
    presetKind: key.kind,
  );

  /// Persists an unfinished session with [config] and returns it as
  /// stored.
  Future<Session> start() async {
    if (!canStart) {
      throw StateError('Session Setup cannot start a session right now');
    }
    final config = this.config;
    state = state.copyWith(isStarting: true);
    try {
      return await ref
          .read(sessionRepositoryProvider)
          .start(config, startedAt: ref.read(clockProvider)());
    } finally {
      // The screen may have been popped (and this provider disposed) while
      // the write was in flight.
      if (ref.mounted) state = state.copyWith(isStarting: false);
    }
  }
}

final sessionSetupControllerProvider = NotifierProvider.autoDispose
    .family<SessionSetupController, SessionSetupState, PresetKey>(
      SessionSetupController.new,
    );
