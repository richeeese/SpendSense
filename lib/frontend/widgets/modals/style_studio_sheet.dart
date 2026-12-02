import 'package:material_ui/material_ui.dart';

import '../../controllers/spendsense_controller.dart';
import '../../theme/app_style.dart';
import '../../theme/app_theme.dart';

Future<void> showStyleStudioSheet({
  required BuildContext context,
  required SpendSenseController controller,
  required VoidCallback onPreviewOnboarding,
  required VoidCallback onOpenSmsTools,
  required VoidCallback onOpenDiagnostics,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final tokens = SpendSenseTokens.of(context);
        return Container(
          decoration: BoxDecoration(
            color: tokens.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border.all(color: tokens.border),
          ),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: tokens.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Icon(Icons.palette_rounded, color: tokens.accent),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Color Palette & Theme Studio',
                            style: TextStyle(
                              color: tokens.textPrimary,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            'Customize Emerald Glass green palettes & Light/Dark mode',
                            style: TextStyle(
                              color: tokens.textSecondary,
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Light / Dark Mode Switcher
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: tokens.surfaceAlt,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        controller.isDarkMode
                            ? Icons.dark_mode_rounded
                            : Icons.light_mode_rounded,
                        color: tokens.accent,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          controller.isDarkMode ? 'Dark Mode' : 'Light Mode',
                          style: TextStyle(
                            color: tokens.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Switch(
                        value: controller.isDarkMode,
                        onChanged: (_) => controller.toggleThemeMode(),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // 4 Selectable Green Color Palette Cards
                for (final styleOption in SpendSenseStyle.values) ...[
                  _StyleOptionTile(
                    option: styleOption,
                    selected: controller.style == styleOption,
                    onTap: () => controller.setStyle(styleOption),
                  ),
                  const SizedBox(height: 10),
                ],

                const SizedBox(height: 8),
                Divider(color: tokens.border),
                const SizedBox(height: 10),

                // Preview & Demo Utilities
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.tonalIcon(
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        onPreviewOnboarding();
                      },
                      icon: const Icon(Icons.slideshow_rounded, size: 18),
                      label: const Text('Preview Onboarding Hero'),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: controller.busy
                          ? null
                          : () async {
                              await controller.loadDemoStudentData();
                              if (ctx.mounted) Navigator.of(ctx).pop();
                            },
                      icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                      label: const Text('Load Demo Data'),
                    ),
                    OutlinedButton.icon(
                      onPressed: controller.busy
                          ? null
                          : () async {
                              await controller.clearFakeData();
                              if (ctx.mounted) Navigator.of(ctx).pop();
                            },
                      icon: Icon(
                        Icons.cleaning_services_rounded,
                        size: 18,
                        color: tokens.warning,
                      ),
                      label: const Text('Clear Fake Data'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        onOpenSmsTools();
                      },
                      icon: const Icon(Icons.sms_rounded, size: 18),
                      label: const Text('SMS Simulator'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        onOpenDiagnostics();
                      },
                      icon: const Icon(Icons.shield_rounded, size: 18),
                      label: const Text('Security & Diagnostics'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

class _StyleOptionTile extends StatelessWidget {
  const _StyleOptionTile({
    required this.option,
    required this.selected,
    required this.onTap,
  });

  final SpendSenseStyle option;
  final bool selected;
  final VoidCallback onTap;

  List<Color> _swatches(SpendSenseStyle s) => switch (s) {
    SpendSenseStyle.emeraldGlass => const [
      Color(0xFF032D22),
      Color(0xFF0E8764),
      Color(0xFF34D399),
    ],
    SpendSenseStyle.limeAura => const [
      Color(0xFF051109),
      Color(0xFFA3E635),
      Color(0xFF38BDF8),
    ],
    SpendSenseStyle.forestLedger => const [
      Color(0xFF133625),
      Color(0xFF4E9A6F),
      Color(0xFFF6F6F0),
    ],
    SpendSenseStyle.mintyMascot => const [
      Color(0xFF1C211D),
      Color(0xFF4CAF5F),
      Color(0xFFECF3D5),
    ],
  };

  @override
  Widget build(BuildContext context) {
    final tokens = SpendSenseTokens.of(context);
    final swatches = _swatches(option);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected
              ? tokens.accent.withValues(alpha: 0.12)
              : tokens.surfaceAlt,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? tokens.accent : tokens.border,
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Column(
              children: [
                for (var i = 0; i < swatches.length; i++)
                  Container(
                    width: 24,
                    height: 11,
                    margin: EdgeInsets.only(bottom: i < 2 ? 2 : 0),
                    decoration: BoxDecoration(
                      color: swatches[i],
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(
                        color: Colors.black.withValues(alpha: 0.12),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    option.name,
                    style: TextStyle(
                      color: tokens.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    option.tagline,
                    style: TextStyle(
                      color: tokens.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              selected
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              color: selected ? tokens.accent : tokens.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}
