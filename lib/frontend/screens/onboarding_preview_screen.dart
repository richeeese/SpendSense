import 'package:material_ui/material_ui.dart';

import '../controllers/spendsense_controller.dart';
import '../theme/app_style.dart';
import '../widgets/frosted_glass.dart';
import '../widgets/spendsense_logo.dart';

/// Emerald Glass Onboarding Hero showcasing the SpendSense Money + Brain logo,
/// pronounced frosted glass feature card, live green palette switcher, and
/// interactive SMS / Notification permission buttons.
class OnboardingPreviewScreen extends StatelessWidget {
  const OnboardingPreviewScreen({
    super.key,
    required this.controller,
  });

  final SpendSenseController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final perms = controller.permissions;
        return Scaffold(
          body: EmeraldBokehBackground(
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 10, 22, 24),
                child: Column(
                  children: [
                    // Top close + live palette switcher
                    Row(
                      children: [
                        IconButton(
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(
                            Icons.close_rounded,
                            color: Colors.white,
                          ),
                        ),
                        Expanded(
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                for (final s in SpendSenseStyle.values)
                                  Padding(
                                    padding: const EdgeInsets.only(right: 6),
                                    child: ChoiceChip(
                                      label: Text(
                                        s.name,
                                        style: const TextStyle(fontSize: 11),
                                      ),
                                      selected: controller.style == s,
                                      onSelected: (_) => controller.setStyle(s),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),

                    // Brain + Money Logo Hero
                    const FrostedGlassContainer(
                      borderRadius: 30,
                      blurSigma: 20,
                      padding: EdgeInsets.all(14),
                      child: SpendSenseLogo(
                        size: 74,
                        showBadgeBackground: false,
                      ),
                    ),
                    const SizedBox(height: 20),

                    const Text(
                      'Smart Sense\nfor Student\nFinance',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 36,
                        fontWeight: FontWeight.w900,
                        height: 1.06,
                        letterSpacing: -1.0,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Auto-captures GCash, Maya, GrabPay & bank SMS offline with private on-device storage.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.80),
                        fontSize: 13.5,
                        height: 1.4,
                      ),
                    ),
                    const Spacer(),

                    // Frosted glass highlight card
                    const FrostedGlassContainer(
                      width: double.infinity,
                      borderRadius: 24,
                      blurSigma: 20,
                      fillAlphaStart: 0.26,
                      fillAlphaEnd: 0.08,
                      borderAlpha: 0.34,
                      padding: EdgeInsets.all(18),
                      child: Row(
                        children: [
                          SpendSenseLogo(size: 46),
                          SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '100% Offline & Private',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                SizedBox(height: 3),
                                Text(
                                  'Your allowance and receipts stay safely encrypted on your device.',
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),

                    // Runtime Permissions Row
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              side: BorderSide(
                                color: Colors.white.withValues(alpha: 0.35),
                              ),
                            ),
                            onPressed: () => controller.requestSmsPermissions(),
                            icon: Icon(
                              perms?.allSmsPermissionsGranted == true
                                  ? Icons.check_circle_rounded
                                  : Icons.sms_rounded,
                              size: 16,
                            ),
                            label: Text(
                              perms?.allSmsPermissionsGranted == true
                                  ? 'SMS Ready'
                                  : 'Allow SMS',
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              side: BorderSide(
                                color: Colors.white.withValues(alpha: 0.35),
                              ),
                            ),
                            onPressed: () =>
                                controller.requestNotificationPermission(),
                            icon: Icon(
                              perms?.notificationsGranted == true
                                  ? Icons.check_circle_rounded
                                  : Icons.notifications_rounded,
                              size: 16,
                            ),
                            label: Text(
                              perms?.notificationsGranted == true
                                  ? 'Alerts Ready'
                                  : 'Allow Alerts',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: const Color(0xFF032D22),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(28),
                          ),
                        ),
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'Enter SpendSense',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            SizedBox(width: 8),
                            Icon(Icons.arrow_forward_rounded, size: 19),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
