import 'dart:async';

import 'package:backsolve_domain/backsolve_domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../navigation/app_routes.dart';
import '../../providers/live_session_controller.dart';
import '../../providers/session_runtime_providers.dart';
import '../../widgets/end_session_sheet.dart';
import 'question_view.dart';

/// The question screen (`/session`): wires the session for [config] to the
/// pure [QuestionView] (feature 003 contracts/presentation.md §5).
///
/// The keypad types, the primary button submits while answering and moves
/// on during feedback, and when the session ends the screen goes to the
/// session end placeholder, replacing the stack.
///
/// During feedback a countdown fills the primary button and moves on by
/// itself when it runs out ([autoAdvanceDelayProvider]). It holds wherever
/// the session is paused and continues from there.
///
/// Each judgement plays its sound and haptics once (FR-018); haptics are
/// skipped while the system asks for reduced motion (research R-12).
///
/// The clock stops while the app is hidden (FR-023). The back chevron and
/// the system back never leave directly: both open the end-session sheet,
/// with the clock stopped (FR-033). There, "End session" finishes an open
/// session, which shows the session end like any other finish, but cancels
/// a fixed or timed one: the screen closes back to the tab the session was
/// started from (Home or Practice, also past Session Setup), with no
/// session end.
class QuestionScreen extends ConsumerStatefulWidget {
  const QuestionScreen({super.key, required this.config});

  final SessionConfig config;

  @override
  ConsumerState<QuestionScreen> createState() => _QuestionScreenState();
}

/// What the auto-advance countdown follows: whether feedback shows, and
/// whether anything pauses the session.
typedef _CountdownInputs = ({SessionPhase phase, bool paused});

class _QuestionScreenState extends ConsumerState<QuestionScreen>
    with SingleTickerProviderStateMixin {
  /// Set once the screen has left (for the placeholder, or back on a
  /// cancel), so it leaves once.
  bool _left = false;

  /// Whether the end-session sheet is open; a second request is ignored.
  bool _sheetOpen = false;

  late final AppLifecycleListener _lifecycle;

  /// The auto-advance countdown, 0 → 1 over the delay; `null` while
  /// auto-advance is off. It keeps its pace under reduced motion
  /// ([AnimationBehavior.preserve]): it measures time, it is not a
  /// transition the system may shorten.
  AnimationController? _countdown;

  LiveSessionController get _controller =>
      ref.read(liveSessionControllerProvider(widget.config).notifier);

  @override
  void initState() {
    super.initState();
    unawaited(ref.read(answerFeedbackProvider).preload());
    final delay = ref.read(autoAdvanceDelayProvider);
    if (delay != null) {
      _countdown = AnimationController(
        vsync: this,
        duration: delay,
        animationBehavior: AnimationBehavior.preserve,
      )..addStatusListener(_onCountdownStatus);
    }
    _lifecycle = AppLifecycleListener(
      onHide: () => _controller.pause(PauseReason.background),
      onShow: () => _controller.resume(PauseReason.background),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _countdown?.dispose();
    super.dispose();
  }

  /// The countdown ran out: the same as tapping "Next question" (or
  /// "Finish").
  void _onCountdownStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) _controller.advance();
  }

  /// Runs the countdown exactly while feedback shows and nothing pauses the
  /// session: a new feedback starts it from empty, a pause holds it where
  /// it is, and leaving feedback clears it.
  void _syncCountdown(_CountdownInputs? previous, _CountdownInputs next) {
    final countdown = _countdown;
    if (countdown == null) return;
    if (next.phase != SessionPhase.feedback) {
      countdown.reset();
      return;
    }
    if (previous?.phase != SessionPhase.feedback) countdown.value = 0;
    if (next.paused) {
      countdown.stop();
    } else {
      unawaited(countdown.forward());
    }
  }

  /// Opens the end-session sheet with the clock stopped, then carries on
  /// exactly where the session was, finishes it (open) or cancels it
  /// (fixed, timed).
  Future<void> _confirmEnd() async {
    if (_sheetOpen || _left) return;
    final controller = _controller;
    final type = widget.config.type;
    _sheetOpen = true;
    controller.pause(PauseReason.sheet);
    final end = await showEndSessionSheet(context, type: type);
    _sheetOpen = false;
    if (!mounted) return;
    if (!end) {
      controller.resume(PauseReason.sheet);
    } else if (type == SessionType.open) {
      // Ending is how an open session finishes: show its end.
      controller.end();
    } else {
      _cancel();
    }
  }

  /// Leaves a fixed or timed session cut short, back to the tab it was
  /// started from (Home or Practice), without a session end: every route
  /// pushed above the shell goes, Session Setup included, and the shell
  /// keeps its selected tab (user request, 2026-12-01). The session stays
  /// paused until its route is gone, which disposes it. A session reached
  /// without the shell below it (a deep link) goes Home.
  void _cancel() {
    _left = true;
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.popUntil((route) => route.isFirst);
    } else {
      context.goNamed(AppRoutes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = liveSessionControllerProvider(widget.config);
    ref.listen(provider.select((view) => view.session.phase), (_, phase) {
      if (phase != SessionPhase.ended || _left) return;
      _left = true;
      context.goNamed(AppRoutes.sessionEnd);
    });
    // A new judgement appears exactly once per Submit (it is cleared when
    // the next question appears), so this fires once per answer.
    ref.listen(provider.select((view) => view.session.judgement), (
      previous,
      judgement,
    ) {
      if (previous != null || judgement == null) return;
      final feedback = ref.read(answerFeedbackProvider);
      final haptics = !MediaQuery.disableAnimationsOf(context);
      unawaited(
        judgement.correct
            ? feedback.correct(haptics: haptics)
            : feedback.incorrect(haptics: haptics),
      );
    });
    ref.listen(
      provider.select<_CountdownInputs>(
        (view) => (phase: view.session.phase, paused: view.paused),
      ),
      _syncCountdown,
    );
    final view = ref.watch(provider);
    final controller = ref.read(provider.notifier);
    // The phase this frame shows decides what the button does: a second tap
    // landing before the next frame repeats the same action, which the
    // controller ignores, so a double tap never judges twice or skips a
    // question.
    final answering = view.session.phase == SessionPhase.answering;
    final feedback = view.session.phase == SessionPhase.feedback;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_confirmEnd());
      },
      child: QuestionView(
        data: QuestionViewData.from(view),
        onBack: () => unawaited(_confirmEnd()),
        onKey: controller.press,
        onPrimary: answering ? controller.submit : controller.advance,
        primaryCountdown: feedback ? _countdown : null,
      ),
    );
  }
}
