import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'setup_back_button.dart';

/// The question screen's header (FR-008, `question_fixed.png`): the rounded
/// back chevron, then the session title, e.g. "Percentages" in `pageTitle`
/// followed by " (Fixed)" in `pageTitleSuffix`. Both parts are one line: a
/// title that does not fit ends in an ellipsis.
class SessionHeader extends StatelessWidget {
  const SessionHeader({
    super.key,
    required this.name,
    required this.typeLabel,
    required this.onBack,
  });

  /// The category name or "Mixed Categories".
  final String name;

  /// "(Fixed)", "(Timed)" or "(Open)".
  final String typeLabel;

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SetupBackButton(onTap: onBack),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(text: name),
                TextSpan(
                  text: ' $typeLabel',
                  style: AppTextStyles.pageTitleSuffix,
                ),
              ],
            ),
            style: AppTextStyles.pageTitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
