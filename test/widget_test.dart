import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendsense/frontend/theme/app_style.dart';
import 'package:spendsense/frontend/theme/app_theme.dart';
import 'package:spendsense/frontend/widgets/animated_rolling_number.dart';
import 'package:spendsense/frontend/widgets/spendsense_logo.dart';
import 'package:spendsense/frontend/widgets/welcome_splash_overlay.dart';

void main() {
  test('All 4 SpendSense color palettes build valid Light and Dark themes', () {
    for (final style in SpendSenseStyle.values) {
      final light = SpendSenseTheme.build(style, Brightness.light);
      final dark = SpendSenseTheme.build(style, Brightness.dark);

      expect(light.brightness, Brightness.light);
      expect(dark.brightness, Brightness.dark);
      expect(light.extension<SpendSenseTokens>()?.style, style);
      expect(dark.extension<SpendSenseTokens>()?.style, style);
    }
  });

  testWidgets('SpendSenseLogo and AnimatedRollingNumber render and settle cleanly', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              SpendSenseLogo(size: 64),
              SpendSenseLogo(size: 64, coinDropProgress: 0.5, rattlePhase: 0.3),
              AnimatedRollingNumber(value: 1234.50),
              AnimatedRollingNumber(value: 1234.50, hidden: true),
            ],
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.byType(SpendSenseLogo), findsNWidgets(2));
    expect(find.text('₱1,234.50'), findsOneWidget);
    expect(find.text('₱ ••••••'), findsOneWidget);
  });

  testWidgets('WelcomeSplashOverlay completes and invokes onFinished', (
    tester,
  ) async {
    var finished = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: SpendSenseTheme.build(
          SpendSenseStyle.emeraldGlass,
          Brightness.light,
        ),
        home: Scaffold(
          body: WelcomeSplashOverlay(
            onFinished: () => finished = true,
          ),
        ),
      ),
    );

    // Trigger post-frame callback + 120ms settle delay + 2750ms animation
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();

    expect(finished, isTrue);
  });
}
