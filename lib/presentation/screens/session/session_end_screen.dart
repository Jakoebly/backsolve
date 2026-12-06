import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../navigation/app_routes.dart';
import '../../theme/app_theme.dart';
import '../../widgets/primary_button.dart';

/// The session end placeholder (FR-036, research R-13), styled like the
/// "coming soon" sheet: "Session complete." in `cardTitle`, then "A result
/// overview will come in a later version." in `subtitle`, with no numbers
/// about the session, and one pinned "Back to Home" button.
///
/// Every session end reaches it with `goNamed`, which replaces the stack, so
/// nothing behind it can be reached. The button and the system back both go
/// Home, onto the shell with the Home tab selected.
class SessionEndScreen extends StatelessWidget {
  const SessionEndScreen({super.key});

  @override
  Widget build(BuildContext context) {
    void goHome() => context.goNamed(AppRoutes.home);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) goHome();
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Session complete.', style: AppTextStyles.cardTitle),
                const SizedBox(height: AppSpacing.xxs),
                const Text(
                  'A result overview will come in a later version.',
                  style: AppTextStyles.subtitle,
                ),
                const Spacer(),
                PrimaryButton(label: 'Back to Home', onPressed: goHome),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
