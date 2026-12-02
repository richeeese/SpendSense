import 'package:material_ui/material_ui.dart';
import 'package:spendsense/backend/spendsense_backend.dart';

import '../../controllers/spendsense_controller.dart';
import '../../theme/app_theme.dart';
import '../../widgets/charts/cash_flow_bar_chart.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/formatters.dart';

/// Option 2 ("Lime Aura") Analytics & Cash Flow screen — inspired by Ref Image 2 (right screen):
/// Monthly/Weekly Cash Flow glass panel with Money In (lime) vs Money Out (sky) dual bars
/// and striped budget allocation cards.
class LimeAuraAnalytics extends StatelessWidget {
  const LimeAuraAnalytics({
    super.key,
    required this.controller,
    required this.onOpenStudio,
    required this.onUpsertBudget,
  });

  final SpendSenseController controller;
  final VoidCallback onOpenStudio;
  final ValueChanged<BudgetModel?> onUpsertBudget;

  List<CashFlowBucket> _buildBuckets() {
    final now = DateTime.now();
    const dayLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final buckets = <CashFlowBucket>[];

    for (var offset = 4; offset >= 0; offset--) {
      final d = DateTime(now.year, now.month, now.day).subtract(
        Duration(days: offset),
      );
      double inSum = 0;
      double outSum = 0;
      for (final tx in controller.transactions) {
        if (tx.timestamp.year == d.year &&
            tx.timestamp.month == d.month &&
            tx.timestamp.day == d.day) {
          if (tx.type == TransactionType.inflow) {
            inSum += tx.amount;
          } else {
            outSum += tx.amount;
          }
        }
      }
      buckets.add(
        CashFlowBucket(
          label: dayLabels[d.weekday - 1],
          inflow: inSum,
          outflow: outSum,
        ),
      );
    }
    return buckets;
  }

  @override
  Widget build(BuildContext context) {
    final tokens = SpendSenseTokens.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dash = controller.dashboard;
    final inflow = dash?.periodInflow ?? 0.0;
    final outflow = dash?.periodOutflow ?? 0.0;
    final buckets = _buildBuckets();

    return Stack(
      children: [
        Positioned(
          top: -80,
          right: -50,
          child: Container(
            width: 300,
            height: 260,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  const Color(0xFFA3E635).withValues(alpha: isDark ? 0.45 : 0.30),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),
        RefreshIndicator(
          onRefresh: () => controller.refreshAll(),
          child: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 120),
              children: [
                Row(
                  children: [
                    Text(
                      'Cash Flow',
                      style: TextStyle(
                        color: tokens.textPrimary,
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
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

                // Signature Cash Flow Glass Panel (Ref Image 2 right screen)
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: tokens.surface.withValues(alpha: isDark ? 0.80 : 0.95),
                    borderRadius: BorderRadius.circular(tokens.cardRadius),
                    border: Border.all(color: tokens.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${SpendSenseFormat.periodLabel(controller.selectedPeriod)} Cash Flow',
                                  style: TextStyle(
                                    color: tokens.textPrimary,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  'Money In vs Money Out (5-day window)',
                                  style: TextStyle(
                                    color: tokens.textSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          PopupMenuButton<BudgetPeriod>(
                            initialValue: controller.selectedPeriod,
                            onSelected: controller.setSelectedPeriod,
                            itemBuilder: (_) => [
                              for (final p in BudgetPeriod.values)
                                PopupMenuItem(
                                  value: p,
                                  child: Text(SpendSenseFormat.periodLabel(p)),
                                ),
                            ],
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: tokens.surfaceAlt,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(color: tokens.border),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    SpendSenseFormat.periodLabel(
                                      controller.selectedPeriod,
                                    ),
                                    style: TextStyle(
                                      color: tokens.textPrimary,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Icon(
                                    Icons.keyboard_arrow_down_rounded,
                                    size: 16,
                                    color: tokens.textPrimary,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Money In',
                                  style: TextStyle(
                                    color: tokens.textSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  SpendSenseFormat.peso(inflow),
                                  style: TextStyle(
                                    color: tokens.textPrimary,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  'Allowance & inflows',
                                  style: TextStyle(
                                    color: tokens.inflow,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Money Out',
                                  style: TextStyle(
                                    color: tokens.textSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  SpendSenseFormat.peso(outflow),
                                  style: TextStyle(
                                    color: tokens.textPrimary,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  'Tracked expenses',
                                  style: TextStyle(
                                    color: tokens.outflow,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      DualCashFlowBarChart(
                        buckets: buckets,
                        inflowColor: tokens.accent,
                        outflowColor: tokens.accentSecondary,
                        labelColor: tokens.textSecondary,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // Allowance Cycle / Budget CTA Card (Ref Image 2 bottom card)
                InkWell(
                  onTap: () => onUpsertBudget(null),
                  borderRadius: BorderRadius.circular(tokens.cardRadius),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: tokens.surface.withValues(alpha: isDark ? 0.80 : 0.95),
                      borderRadius: BorderRadius.circular(tokens.cardRadius),
                      border: Border.all(color: tokens.border),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: tokens.accent.withValues(alpha: 0.18),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.autorenew_rounded,
                            color: tokens.accent,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Set Up Allowance Budget Cycle',
                                style: TextStyle(
                                  color: tokens.textPrimary,
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Align weekly/monthly spending caps with offline OS alerts.',
                                style: TextStyle(
                                  color: tokens.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.add_circle_outline_rounded, color: tokens.accent),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 16),
                if (controller.budgetStatuses.isNotEmpty) ...[
                  Text(
                    'Active Envelopes (Tap to Edit)',
                    style: TextStyle(
                      color: tokens.textPrimary,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  for (var i = 0; i < controller.budgetStatuses.length; i++) ...[
                    _LimeBudgetTile(
                      status: controller.budgetStatuses[i],
                      fillColor:
                          i.isEven ? tokens.accent : tokens.accentSecondary,
                      onTap: () =>
                          onUpsertBudget(controller.budgetStatuses[i].budget),
                    ),
                    const SizedBox(height: 10),
                  ],
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _LimeBudgetTile extends StatelessWidget {
  const _LimeBudgetTile({
    required this.status,
    required this.fillColor,
    required this.onTap,
  });

  final BudgetStatusModel status;
  final Color fillColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = SpendSenseTokens.of(context);
    final activeColor = status.severity == BudgetAlertSeverity.exceeded
        ? tokens.danger
        : status.severity == BudgetAlertSeverity.warning
            ? tokens.warning
            : fillColor;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: tokens.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: tokens.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  status.budget.name,
                  style: TextStyle(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '${status.utilizationPercent.toStringAsFixed(0)}%',
                  style: TextStyle(
                    color: activeColor,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            StripedProgressBar(
              fraction: status.utilizationPercent / 100.0,
              fillColor: activeColor,
              trackColor: tokens.surfaceAlt,
            ),
            const SizedBox(height: 6),
            Text(
              '${SpendSenseFormat.peso(status.spentAmount)} / ${SpendSenseFormat.peso(status.budget.limitAmount)}',
              style: TextStyle(color: tokens.textSecondary, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}
