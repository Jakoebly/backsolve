import 'package:backsolve/presentation/theme/app_theme.dart';
import 'package:backsolve/presentation/widgets/primary_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// The auto-advance fill must keep the button's rounded corners: the
/// button clips to its shape while a countdown shows (user report,
/// 2026-12-01: the left end came out square). The pixels are checked by
/// the question_correct / question_incorrect goldens.
void main() {
  Future<Material> pumpButton(
    WidgetTester tester, {
    Animation<double>? countdown,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: Scaffold(
          body: PrimaryButton(
            label: 'Next question',
            onPressed: () {},
            countdown: countdown,
          ),
        ),
      ),
    );
    return tester.widget<Material>(
      find
          .descendant(
            of: find.byType(PrimaryButton),
            matching: find.byType(Material),
          )
          .first,
    );
  }

  testWidgets('with a countdown the button clips the fill to its shape', (
    tester,
  ) async {
    final material = await pumpButton(
      tester,
      countdown: const AlwaysStoppedAnimation(0.75),
    );
    expect(material.clipBehavior, Clip.antiAlias);
    expect(
      material.shape,
      const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
    );
  });

  testWidgets('without one it does not clip (nothing to clip)', (tester) async {
    final material = await pumpButton(tester);
    expect(material.clipBehavior, Clip.none);
  });
}
