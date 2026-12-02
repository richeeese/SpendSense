import 'package:material_ui/material_ui.dart';
import 'package:spendsense/backend/spendsense_backend.dart';

import '../../controllers/spendsense_controller.dart';
import '../../theme/app_theme.dart';
import '../../widgets/charts/donut_and_trend_chart.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/formatters.dart';

/// Option 3 ("Forest Ledger") Analytics screen — inspired by Ref Image 3 (right screen):
/// segmented period pills, green Donut Ring chart + 2-column percentage legend,
/// "under budget!" leaf insight card, and vertical bar spending trend chart.
class ForestLedgerAnalytics extends StatelessWidget {
  const ForestLedgerAnalytics({
    super.key,
    required this.controller,
    required this.onOpenStudio,
    required this.onUpsertBudget,
  });

  final SpendSenseController controller;
  final VoidCallback onOpenStudio;
  final ValueChanged<BudgetModel?> onUpsertBudget;

  List<TrendBarPoint> _buildTrendPoints() {
    final now = DateTime.now();
    const dayLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final points = <TrendBarPoint>[];
    for (var offset = 5; offset >= 0; offset--) {
      final d = DateTime(now.year, now.month, now.day)
          .subtract(Duration(days: offset));
      double sum = 0;
      for (final tx in controller.transactions) {
        if (tx.type == TransactionType.outflow &&
            tx.timestamp.year == d.year &&
            tx.timestamp.month == d.month &&
            tx.timestamp.day == d.day) {
          sum += tx.amount;
        }
      }
      points.add(
        TrendBarPoint(
          label: dayLabels[d.weekday - 1],
          amount: sum,
          highlighted: offset == 0,
        ),
      );
    }
    return points;
  }

  @override
  Widget build(BuildContext context) {
    final tokens = SpendSenseTokens.of(context);
    final dash = controller.dashboard;
    final totalOutflow = dash?.periodOutflow ?? 0.0;
    final categories = controller.categoryBreakdown;
    final primaryBudget = controller.budgetStatuses.isNotEmpty
        ? controller.budgetStatuses.first
        : null;
    final trendPoints = _buildTrendPoints();

    return RefreshIndicator(
      onRefresh: () => controller.refreshAll(),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 115),
          children: [
            Row(
              children: [
                Text(
                  'Analytics',
                  style: TextStyle(
                    color: tokens.textPrimary,
                    fontSize: 22,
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

            // Segmented Period Pill Strip (Ref Image 3)
            Row(
              children: [
                for (final p in BudgetPeriod.values) ...[
                  Expanded(
                    child: InkWell(
                      onTap: () => controller.setSelectedPeriod(p),
                      borderRadius: BorderRadius.circular(22),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: controller.selectedPeriod == p
                              ? tokens.accent
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(22),
                        ),
                        child: Center(
                          child: Text(
                            SpendSenseFormat.periodLabel(p),
                            style: TextStyle(
                              color: controller.selectedPeriod == p
                                  ? Colors.white
                                  : tokens.textSecondary,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 18),

            // Your Spending Donut Card
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: tokens.surface,
                borderRadius: BorderRadius.circular(tokens.cardRadius),
                border: Border.all(color: tokens.border),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Your Spending',
                        style: TextStyle(
                          color: tokens.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        SpendSenseFormat.periodLabel(controller.selectedPeriod),
                        style: TextStyle(
                          color: tokens.textSecondary,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ForestDonutChart(
                    categories: categories,
                    totalSpent: totalOutflow,
                    centerTextColor: tokens.textPrimary,
                    subtitleColor: tokens.textSecondary,
                  ),
                  const SizedBox(height: 18),
                  if (categories.isNotEmpty)
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: categories.take(6).length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisSpacing: 8,
                        crossAxisSpacing: 16,
                        childAspectRatio: 5.0,
                      ),
                      itemBuilder: (context, idx) {
                        final item = categories[idx];
                        final dotColor = ForestDonutChart
                            .palette[idx % ForestDonutChart.palette.length];
                        return Row(
                          children: [
                            Container(
                              width: 9,
                              height: 9,
                              decoration: BoxDecoration(
                                color: dotColor,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 7),
                            Expanded(
                              child: Text(
                                item.category.displayName.split(' ').first,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: tokens.textPrimary,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Text(
                              '${item.percentageOfOutflow.toStringAsFixed(0)}%',
                              style: TextStyle(
                                color: tokens.textPrimary,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // Signature Leaf Insight Banner (Ref Image 3: "You're 12% under budget!")
            InkWell(
              onTap: () => onUpsertBudget(primaryBudget?.budget),
              borderRadius: BorderRadius.circular(18),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: tokens.surfaceAlt,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: tokens.border),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: tokens.accent.withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.eco_rounded,
                        color: primaryBudget?.severity ==
                                BudgetAlertSeverity.exceeded
                            ? tokens.danger
                            : tokens.accent,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _budgetHeadline(primaryBudget),
                            style: TextStyle(
                              color: tokens.textPrimary,
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _budgetSubtitle(primaryBudget),
                            style: TextStyle(
                              color: tokens.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: tokens.textSecondary,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Spending Trend Bar Chart Card (Ref Image 3 bottom)
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: tokens.surface,
                borderRadius: BorderRadius.circular(tokens.cardRadius),
                border: Border.all(color: tokens.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Spending Trend (Last 6 Days)',
                    style: TextStyle(
                      color: tokens.textPrimary,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SpendingTrendChart(
                    points: trendPoints,
                    barColor: tokens.accentSecondary.withValues(alpha: 0.45),
                    highlightColor: tokens.accent,
                    labelColor: tokens.textSecondary,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            // Budgets List
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Budget Envelopes',
                  style: TextStyle(
                    color: tokens.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                TextButton.icon(
                  onPressed: () => onUpsertBudget(null),
                  icon: const Icon(Icons.add_rounded, size: 17),
                  label: const Text('Add Budget'),
                ),
              ],
            ),
            for (final status in controller.budgetStatuses) ...[
              InkWell(
                onTap: () => onUpsertBudget(status.budget),
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: tokens.surface,
                    borderRadius: BorderRadius.circular(16),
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
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Text(
                            '${SpendSenseFormat.peso(status.spentAmount)} / ${SpendSenseFormat.peso(status.budget.limitAmount)}',
                            style: TextStyle(
                              color: tokens.textSecondary,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          minHeight: 7,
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

  String _budgetHeadline(BudgetStatusModel? status) {
    if (status == null) return 'Create your first weekly budget!';
    final remainingPct = (100 - status.utilizationPercent).clamp(0, 100);
    return switch (status.severity) {
      BudgetAlertSeverity.ok =>
        'You\'re ${remainingPct.toStringAsFixed(0)}% under "${status.budget.name}"!',
      BudgetAlertSeverity.warning =>
        'Heads up: ${status.utilizationPercent.toStringAsFixed(0)}% of "${status.budget.name}" used',
      BudgetAlertSeverity.exceeded =>
        'Exceeded "${status.budget.name}" (${status.utilizationPercent.toStringAsFixed(0)}%)',
    };
  }

  String _budgetSubtitle(BudgetStatusModel? status) {
    if (status == null) {
      return 'Tap here to set an offline allowance limit with 80% / 100% alerts.';
    }
    return '${SpendSenseFormat.peso(status.remainingAmount)} remaining for this ${status.budget.period.wireValue.toLowerCase()} cycle.';
  }
}
