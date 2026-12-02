import 'package:material_ui/material_ui.dart';
import 'package:spendsense/backend/spendsense_backend.dart';

import '../../controllers/spendsense_controller.dart';
import '../../theme/app_theme.dart';
import '../../widgets/charts/minty_mascot_painter.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/formatters.dart';

/// Option 4 ("Minty Mascot") Analytics & Budget Tips screen — inspired by Ref Image 4 (right screen):
/// celebratory green Triangle Mascot with confetti, dynamic speech bubble, helpful student tips,
/// and cheerful rounded budget progress cards.
class MintyMascotAnalytics extends StatelessWidget {
  const MintyMascotAnalytics({
    super.key,
    required this.controller,
    required this.onOpenStudio,
    required this.onUpsertBudget,
  });

  final SpendSenseController controller;
  final VoidCallback onOpenStudio;
  final ValueChanged<BudgetModel?> onUpsertBudget;

  @override
  Widget build(BuildContext context) {
    final tokens = SpendSenseTokens.of(context);
    final mood = controller.overallBudgetSeverity;
    final dash = controller.dashboard;
    final topCategory = controller.categoryBreakdown.isNotEmpty
        ? controller.categoryBreakdown.first
        : null;

    final badgeText = switch (mood) {
      BudgetAlertSeverity.ok => 'GOOD JOB!',
      BudgetAlertSeverity.warning => 'WATCH OUT!',
      BudgetAlertSeverity.exceeded => 'OVER LIMIT!',
    };

    return RefreshIndicator(
      onRefresh: () => controller.refreshAll(),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 120),
          children: [
            Row(
              children: [
                Text(
                  'Budget Buddy',
                  style: TextStyle(
                    color: tokens.textPrimary,
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const Spacer(),
                StyleStudioPill(
                  controller: controller,
                  onOpenStudio: onOpenStudio,
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Celebratory Triangle Mascot Centerpiece (Ref Image 4 right screen!)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: tokens.surface,
                borderRadius: BorderRadius.circular(tokens.cardRadius),
                border: Border.all(color: tokens.border),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      MintyMascotWidget(
                        mood: mood,
                        shape: MascotShape.triangle,
                        size: 120,
                        showConfetti: mood == BudgetAlertSeverity.ok,
                      ),
                      const SizedBox(width: 8),
                      MascotSpeechBubble(
                        text: badgeText,
                        backgroundColor: tokens.surfaceAlt,
                        textColor: tokens.textPrimary,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: tokens.surfaceAlt,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        Column(
                          children: [
                            Text(
                              'Inflow',
                              style: TextStyle(
                                color: tokens.textSecondary,
                                fontSize: 11.5,
                              ),
                            ),
                            Text(
                              SpendSenseFormat.peso(dash?.periodInflow ?? 0),
                              style: TextStyle(
                                color: tokens.inflow,
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                        Container(width: 1, height: 28, color: tokens.border),
                        Column(
                          children: [
                            Text(
                              'Spent',
                              style: TextStyle(
                                color: tokens.textSecondary,
                                fontSize: 11.5,
                              ),
                            ),
                            Text(
                              SpendSenseFormat.peso(dash?.periodOutflow ?? 0),
                              style: TextStyle(
                                color: tokens.textPrimary,
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            // "Helpful Tips" Section (Ref Image 4!)
            Text(
              'Helpful Tips',
              style: TextStyle(
                color: tokens.textPrimary,
                fontSize: 17,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 10),
            _TipPillCard(
              icon: Icons.local_dining_rounded,
              text: topCategory != null
                  ? 'Top spending category: ${topCategory.category.displayName} (${topCategory.percentageOfOutflow.toStringAsFixed(0)}% of outflow).'
                  : 'Track campus canteen & jeepney cash entries right after paying.',
            ),
            const SizedBox(height: 8),
            const _TipPillCard(
              icon: Icons.lock_rounded,
              text:
                  '100% offline & AES-256 encrypted — your student allowance never leaves this phone.',
            ),

            const SizedBox(height: 18),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'My Budget Goals',
                  style: TextStyle(
                    color: tokens.textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                FilledButton.icon(
                  onPressed: () => onUpsertBudget(null),
                  icon: const Icon(Icons.add_rounded, size: 17),
                  label: const Text('New Goal'),
                ),
              ],
            ),
            const SizedBox(height: 10),

            for (final status in controller.budgetStatuses) ...[
              InkWell(
                onTap: () => onUpsertBudget(status.budget),
                borderRadius: BorderRadius.circular(22),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: tokens.surface,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: tokens.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              status.budget.name,
                              style: TextStyle(
                                color: tokens.textPrimary,
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: (status.severity ==
                                          BudgetAlertSeverity.exceeded
                                      ? tokens.danger
                                      : status.severity ==
                                              BudgetAlertSeverity.warning
                                          ? tokens.warning
                                          : tokens.accent)
                                  .withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '${status.utilizationPercent.toStringAsFixed(0)}% • ${status.severity.wireValue}',
                              style: TextStyle(
                                color: status.severity ==
                                        BudgetAlertSeverity.exceeded
                                    ? tokens.danger
                                    : status.severity ==
                                            BudgetAlertSeverity.warning
                                        ? tokens.warning
                                        : tokens.accent,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          minHeight: 10,
                          value: (status.utilizationPercent / 100.0)
                              .clamp(0.0, 1.0),
                          color: status.severity == BudgetAlertSeverity.exceeded
                              ? tokens.danger
                              : status.severity == BudgetAlertSeverity.warning
                                  ? tokens.warning
                                  : tokens.accent,
                          backgroundColor: tokens.surfaceAlt,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${SpendSenseFormat.peso(status.spentAmount)} spent • ${SpendSenseFormat.peso(status.remainingAmount)} left',
                        style: TextStyle(
                          color: tokens.textSecondary,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TipPillCard extends StatelessWidget {
  const _TipPillCard({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final tokens = SpendSenseTokens.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: tokens.border),
      ),
      child: Row(
        children: [
          Icon(icon, color: tokens.accent, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: tokens.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w600,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
