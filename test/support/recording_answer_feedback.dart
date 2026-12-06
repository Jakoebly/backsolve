import 'package:backsolve/presentation/feedback/answer_feedback.dart';

/// An [AnswerFeedback] that plays nothing and records every call, in
/// order: `preload`, `correct(haptics: true)`, `incorrect(haptics: false)`…
/// Override `answerFeedbackProvider` with it so no test touches the audio
/// plugin.
class RecordingAnswerFeedback implements AnswerFeedback {
  /// Every call so far, oldest first.
  final List<String> calls = [];

  /// The `correct(…)` and `incorrect(…)` calls only.
  List<String> get verdicts => [
    for (final call in calls)
      if (call != 'preload' && call != 'dispose') call,
  ];

  @override
  Future<void> preload() async => calls.add('preload');

  @override
  Future<void> correct({required bool haptics}) async =>
      calls.add('correct(haptics: $haptics)');

  @override
  Future<void> incorrect({required bool haptics}) async =>
      calls.add('incorrect(haptics: $haptics)');

  @override
  Future<void> dispose() async => calls.add('dispose');
}
