import 'package:backsolve_domain/backsolve_domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'session_runtime_providers.dart';

/// Why the question's stopwatch is paused (research R-07). It runs only
/// while no reason is active and the user is answering.
enum PauseReason {
  /// The end-session sheet is open.
  sheet,

  /// The app is hidden.
  background,
}

/// What [liveSessionControllerProvider] publishes (feature 003
/// contracts/presentation.md §3).
final class LiveSessionView {
  const LiveSessionView({
    required this.session,
    required this.remaining,
    required this.paused,
  });

  /// The session's rules state.
  final LiveSession session;

  /// The timed clock as of this snapshot; `null` for fixed and open
  /// sessions.
  final Duration? remaining;

  /// Whether any [PauseReason] is active.
  final bool paused;

  @override
  String toString() =>
      'LiveSessionView($session, remaining: $remaining, paused: $paused)';
}

/// One running session: the domain [SessionEngine] plus what the domain
/// leaves out, time and pauses (research R-07, R-08).
///
/// It owns one [PausableStopwatch] per question, started when the question
/// appears and read at Submit, which gives both the adaptive answering time
/// and the timed clock. Every method is a no-op in a phase where it does not
/// apply, so double taps can neither judge twice nor skip a question.
///
/// [LiveSessionView.remaining] is refreshed on every action; the timed
/// session's 100 ms ticker and its expiry at 0:00 are not wired yet.
class LiveSessionController extends Notifier<LiveSessionView> {
  LiveSessionController(this.config);

  /// The session as started; the provider family's key.
  final SessionConfig config;

  late SessionEngine _engine;
  late Duration Function() _clock;
  late PausableStopwatch _stopwatch;
  final Set<PauseReason> _pauseReasons = {};

  /// Draws the first question from the content subset of [config]'s
  /// categories (FR-003) and starts its stopwatch.
  ///
  /// Throws a [StateError] when none of the categories has content:
  /// `launchSession` shows "coming soon" instead of opening such a session.
  @override
  LiveSessionView build() {
    final categories = [
      for (final id in contentCategoryIds(config.categoryIds))
        findCategoryDefinition(id)!,
    ];
    if (categories.isEmpty) {
      throw StateError(
        'None of ${config.categoryIds} has questions; a session cannot start',
      );
    }
    _engine = SessionEngine(
      config: config,
      generator: QuestionGenerator(
        categories: categories,
        random: ref.read(randomProvider),
      ),
    );
    _clock = ref.read(monotonicClockProvider);
    _pauseReasons.clear();
    final session = _engine.start();
    _stopwatch = PausableStopwatch(_clock)..start();
    return _view(session);
  }

  LiveSession get _session => state.session;

  /// Types [key] while answering (FR-014).
  void press(KeypadKey key) {
    final next = _engine.press(_session, key);
    if (identical(next, _session)) return;
    state = _view(next);
  }

  /// Judges the typed answer once, with the question's answering time
  /// (FR-017). In a timed session whose clock is already used up, the
  /// engine expires the session instead: the clock wins.
  void submit() {
    final current = _session;
    if (!current.canSubmit) return;
    final next = _engine.submit(current, elapsed: _stopwatch.elapsed);
    _stopwatch.pause();
    state = _view(next);
  }

  /// Leaves feedback: the next question, with a new stopwatch, or the end
  /// of a fixed set (FR-019).
  void advance() {
    final current = _session;
    if (current.phase != SessionPhase.feedback) return;
    final next = _engine.advance(current);
    if (next.phase == SessionPhase.answering) {
      _stopwatch = PausableStopwatch(_clock)..start();
      if (_pauseReasons.isNotEmpty) _stopwatch.pause();
    }
    state = _view(next);
  }

  /// Stops the clock for [reason] (FR-023). Several reasons can be active
  /// at once; a repeated reason is a no-op.
  void pause(PauseReason reason) {
    if (_session.phase == SessionPhase.ended) return;
    if (!_pauseReasons.add(reason)) return;
    _stopwatch.pause();
    state = _view(_session);
  }

  /// Lifts [reason]. The clock runs again only when no reason is left and
  /// the user is answering; during feedback it stays stopped.
  void resume(PauseReason reason) {
    if (_session.phase == SessionPhase.ended) return;
    if (!_pauseReasons.remove(reason)) return;
    if (_pauseReasons.isEmpty && _session.phase == SessionPhase.answering) {
      _stopwatch.resume();
    }
    state = _view(_session);
  }

  /// Ends the session from the end-session sheet, in any phase (FR-034).
  void end() {
    final current = _session;
    if (current.phase == SessionPhase.ended) return;
    _stopwatch.pause();
    state = _view(_engine.end(current));
  }

  LiveSessionView _view(LiveSession session) => LiveSessionView(
    session: session,
    remaining: session.isTimed
        ? _engine.remaining(session, currentElapsed: _stopwatch.elapsed)
        : null,
    paused: _pauseReasons.isNotEmpty,
  );
}

/// The running session for a config: alive while the question screen is
/// open, so rotation keeps it; leaving the route disposes it, so every
/// start is a fresh session (research R-08).
final liveSessionControllerProvider = NotifierProvider.autoDispose
    .family<LiveSessionController, LiveSessionView, SessionConfig>(
      LiveSessionController.new,
    );
