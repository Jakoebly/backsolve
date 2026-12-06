import 'dart:async';

import 'package:backsolve_domain/backsolve_domain.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../navigation/app_routes.dart';
import '../navigation/session_route_params.dart';
import '../widgets/coming_soon_sheet.dart';

/// Starts a session from any entry point: Home's quick start, Practice's
/// quick starts and Session Setup's Start (research R-11).
///
/// - If none of [config]'s categories has questions, it shows the existing
///   "Question answering is coming soon" sheet and persists nothing
///   (FR-004, FR-006).
/// - Otherwise it awaits [persist], the entry point's existing start
///   (`QuickStart.start` or `SessionSetupController.start`), so feature
///   001's start record is created unchanged (FR-006), and then pushes the
///   question screen. Push, not go: the question screen's back is caught
///   by the end-session sheet instead of leaving the stack.
///
/// The returned future completes once the sheet is closed or the question
/// screen is pushed; it does not wait for the session to end.
Future<void> launchSession(
  BuildContext context,
  WidgetRef ref, {
  required SessionConfig config,
  required Future<Object?> Function() persist,
}) async {
  if (!hasAnyContent(config.categoryIds)) {
    await showComingSoon(context, 'Question answering');
    return;
  }
  await persist();
  if (!context.mounted) return;
  unawaited(
    context.pushNamed(
      AppRoutes.session,
      queryParameters: SessionRouteParams.encode(config),
    ),
  );
}
