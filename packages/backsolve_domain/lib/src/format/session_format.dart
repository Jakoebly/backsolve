import '../categories/category_registry.dart';
import '../models/difficulty_level.dart';
import '../models/session_type.dart';

/// The question screen's display strings (data-model.md §6). Kept in the
/// domain so the wording and the rounding rules are unit-tested once.

/// The session title shown before the type label (FR-008): the category's
/// registered name for a session configured with one category, otherwise
/// "Mixed Categories". The title follows the *configured* categories, not
/// the subset with content that questions are drawn from.
///
/// Throws an [ArgumentError] for an empty list, or for a single id that is
/// not registered (the route codec rejects those before a session starts).
String sessionTitleName(List<String> categoryIds) {
  if (categoryIds.isEmpty) {
    throw ArgumentError.value(categoryIds, 'categoryIds', 'is empty');
  }
  if (categoryIds.length > 1) return 'Mixed Categories';
  final definition = findCategoryDefinition(categoryIds.single);
  if (definition == null) {
    throw ArgumentError.value(
      categoryIds.single,
      'categoryIds',
      'is not a registered category',
    );
  }
  return definition.name;
}

/// The grey suffix after the title: "(Fixed)", "(Timed)" or "(Open)".
String sessionTypeLabel(SessionType type) => switch (type) {
  SessionType.fixedSet => '(Fixed)',
  SessionType.timed => '(Timed)',
  SessionType.open => '(Open)',
};

/// The timed clock as `m:ss`, rounded **up** to the whole second, so it
/// reads `1:00` at the start and `0:00` only once time is up (research
/// R-07). A negative [remaining] reads `0:00`.
String formatClock(Duration remaining) {
  final seconds = _ceilSeconds(remaining);
  final minutes = seconds ~/ 60;
  final rest = (seconds % 60).toString().padLeft(2, '0');
  return '$minutes:$rest';
}

/// Whether the clock reads `0:10` or less, so the time label and the bar
/// turn red (FR-021): true at exactly 10 s, false at 10.01 s (`0:11`).
bool isFinalSeconds(Duration remaining) => _ceilSeconds(remaining) <= 10;

/// The question card's level label: "LEVEL 4".
String formatLevelLabel(DifficultyLevel level) => 'LEVEL ${level.number}';

/// The typed answer as displayed: commas between thousands in the integer
/// part, everything after it exactly as typed (`'1234.'` → `'1,234.'`,
/// `'0.5'` → `'0.5'`, `'123456'` → `'123,456'`). Display only: the raw text
/// is what gets judged, and the commas never count toward the six digits.
///
/// Idempotent: commas already in [raw] are regrouped, so an already
/// grouped `Question.displayAnswer` (`'3,000'`) passes through unchanged.
String formatAnswerText(String raw) {
  final text = raw.replaceAll(',', '');
  final point = text.indexOf('.');
  final whole = point < 0 ? text : text.substring(0, point);
  final rest = point < 0 ? '' : text.substring(point);
  final buffer = StringBuffer();
  for (var i = 0; i < whole.length; i++) {
    if (i > 0 && (whole.length - i) % 3 == 0) buffer.write(',');
    buffer.write(whole[i]);
  }
  return '$buffer$rest';
}

int _ceilSeconds(Duration d) {
  final micros = d.inMicroseconds;
  if (micros <= 0) return 0;
  const perSecond = Duration.microsecondsPerSecond;
  return (micros + perSecond - 1) ~/ perSecond;
}
