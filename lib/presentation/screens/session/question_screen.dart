import 'package:backsolve_domain/backsolve_domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../navigation/app_routes.dart';
import '../../providers/live_session_controller.dart';
import 'question_view.dart';

/// The question screen (`/session`): wires the session for [config] to the
/// pure [QuestionView] (feature 003 contracts/presentation.md §5).
///
/// The keypad types, the primary button submits while answering and moves
/// on during feedback, and when the session ends the screen goes to the
/// session end placeholder, replacing the stack.
class QuestionScreen extends ConsumerStatefulWidget {
  const QuestionScreen({super.key, required this.config});

  final SessionConfig config;

  @override
  ConsumerState<QuestionScreen> createState() => _QuestionScreenState();
}

class _QuestionScreenState extends ConsumerState<QuestionScreen> {
  /// Set once the screen has left for the placeholder, so it goes once.
  bool _left = false;

  @override
  Widget build(BuildContext context) {
    final provider = liveSessionControllerProvider(widget.config);
    ref.listen(provider.select((view) => view.session.phase), (_, phase) {
      if (phase != SessionPhase.ended || _left) return;
      _left = true;
      context.goNamed(AppRoutes.sessionEnd);
    });
    final view = ref.watch(provider);
    final controller = ref.read(provider.notifier);
    // The phase this frame shows decides what the button does: a second tap
    // landing before the next frame repeats the same action, which the
    // controller ignores, so a double tap never judges twice or skips a
    // question.
    final answering = view.session.phase == SessionPhase.answering;
    return QuestionView(
      data: QuestionViewData.from(view),
      onBack: () => Navigator.maybePop(context),
      onKey: controller.press,
      onPrimary: answering ? controller.submit : controller.advance,
    );
  }
}
