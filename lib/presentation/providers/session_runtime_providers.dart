import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../feedback/answer_feedback.dart';

/// Randomness for drawing questions (research R-06). Tests override it with
/// `Random(seed)` so sessions are repeatable.
final randomProvider = Provider<Random>((_) => Random());

/// Monotonic time since the provider was first read (research R-07): one
/// started [Stopwatch], immune to wall-clock changes. Tests override it with
/// a fake they advance together with `tester.pump(d)`.
final monotonicClockProvider = Provider<Duration Function()>((_) {
  final stopwatch = Stopwatch()..start();
  return () => stopwatch.elapsed;
});

/// Sound and haptics after each judged answer (research R-01, R-12). Kept
/// for the app's lifetime, so the sounds are loaded once. Tests override it
/// with a recording fake: platform plugins cannot run in widget tests.
final answerFeedbackProvider = Provider<AnswerFeedback>((ref) {
  final feedback = AudioAnswerFeedback();
  ref.onDispose(feedback.dispose);
  return feedback;
});
