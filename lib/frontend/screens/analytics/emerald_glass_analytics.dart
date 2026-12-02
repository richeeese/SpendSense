import 'package:material_ui/material_ui.dart';
import 'package:spendsense/backend/spendsense_backend.dart';

import '../../controllers/spendsense_controller.dart';
import '../../theme/app_theme.dart';
import '../../widgets/animated_rolling_number.dart';
import '../../widgets/charts/bubble_cluster_chart.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/formatters.dart';
import '../../widgets/frosted_glass.dart';

/// Emerald Glass Expenses & Budgets screen featuring:
/// - Deep emerald bokeh hero with continuously hovering/floating frosted category bubbles
/// - Animated rolling count-up Total Expenses & category amounts on tab entry
/// - Smoothly animated budget envelope progress bars
class EmeraldGlassAnalytics extends StatelessWidget {
  const EmeraldGlassAnalytics({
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
    final dash = controller.dashboard;
    final totalOutflow = dash?.periodOutflow ?? 0.0;
    final categories = controller.categoryBreakdown;
    final replayKey = 'exp_${controller.tabVisitCount}_${controller.selectedPeriod.wireValue}';

    return RefreshIndicator(
      onRefresh: () => controller.refreshAll(),
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: EmeraldBokehBackground(
              child: SafeArea(
                bottom: false,
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 10, 18, 6),
                      child: Row(
                        children: [
                          const Text(
                            'Expenses',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 21,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const Spacer(),
                          StyleStudioPill(
                            controller: controller,
                            onOpenStudio: onOpenStudio,
                            onDarkHero: true,
                          ),
                        ],
                      ),
                    ),

                    // Frosted period selector pills
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      child: Row(
                        children: [
                          for (final p in BudgetPeriod.values)
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: TactileScale(
                                onTap: () => controller.setSelectedPeriod(p),
                                child: FrostedGlassContainer(
                                  borderRadius: 18,
                                  blurSigma: 12,
                                  fillAlphaStart:
                                      controller.selectedPeriod == p ? 0.34 : 0.14,
                                  fillAlphaEnd:
                                      controller.selectedPeriod == p ? 0.18 : 0.06,
                                  borderAlpha:
                                      controller.selectedPeriod == p ? 0.50 : 0.20,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  child: Text(
                                    SpendSenseFormat.periodLabel(p),
                                    style: TextStyle(
                                      color: Colors.white.withValues(
                                        alpha: controller.selectedPeriod == p
                                            ? 1.0
                                            : 0.78,
                                      ),
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),

                    // Continuously Hovering Frosted Category Bubbles
                    BubbleClusterChart(
                      categories: categories,
                      height: 280,
                      balanceHidden: controller.balanceHidden,
                    ),

                    // Lower rounded sheet header
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                      decoration: BoxDecoration(
                        color: tokens.canvas,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(30),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    'Total Expenses',
                                    style: TextStyle(
                                      color: tokens.textPrimary,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    onPressed: controller.toggleBalanceHidden,
                                    icon: Icon(
                                      controller.balanceHidden
                                          ? Icons.visibility_off_rounded
                                          : Icons.visibility_rounded,
                                      size: 18,
                                      color: tokens.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                              TextButton.icon(
                                onPressed: () => onUpsertBudget(null),
                                icon: const Icon(Icons.add_rounded, size: 17),
                                label: const Text('New Budget'),
                              ),
                            ],
                          ),
                          AnimatedRollingNumber(
                            value: totalOutflow,
                            hidden: controller.balanceHidden,
                            splitCents: true,
                            replayKey: replayKey,
                            style: TextStyle(
                              color: tokens.textPrimary,
                              fontSize: 32,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.9,
                            ),
                            centsStyle: TextStyle(
                              color: tokens.textSecondary,
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 120),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // 2-Column Top Categories Grid with Rolling Amounts
                if (categories.isNotEmpty) ...[
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: categories.take(4).length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 1.72,
                    ),
                    itemBuilder: (context, idx) {
                      final cat = categories[idx];
                      return StaggeredFadeSlide(
                        index: idx,
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: tokens.surface,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: tokens.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      cat.category.displayName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: tokens.textSecondary,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  Icon(
                                    SpendSenseFormat.categoryIcon(cat.category),
                                    size: 16,
                                    color: tokens.accent,
                                  ),
                                ],
                              ),
                              AnimatedRollingNumber(
                                value: cat.totalAmount,
                                hidden: controller.balanceHidden,
                                replayKey: '${replayKey}_cat_$idx',
                                style: TextStyle(
                                  color: tokens.textPrimary,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 20),
                ],

                // Budget Envelopes Section
                Text(
                  'Budget Envelopes',
                  style: TextStyle(
                    color: tokens.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                if (controller.budgetStatuses.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: tokens.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: tokens.border),
                    ),
                    child: Text(
                      'No budgets yet. Tap "New Budget" to receive offline 80% warning & 100% exceeded alerts.',
                      style: TextStyle(color: tokens.textSecondary),
                    ),
                  )
                else
                  for (var i = 0; i < controller.budgetStatuses.length; i++) ...[
                    StaggeredFadeSlide(
                      index: i,
                      child: _AnimatedBudgetCard(
                        status: controller.budgetStatuses[i],
                        balanceHidden: controller.balanceHidden,
                        replayKey: '${replayKey}_b_$i',
                        onTap: () =>
                            onUpsertBudget(controller.budgetStatuses[i].budget),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

class _AnimatedBudgetCard extends StatelessWidget {
  const _AnimatedBudgetCard({
    required this.status,
    required this.balanceHidden,
    required this.replayKey,
    required this.onTap,
  });

  final BudgetStatusModel status;
  final bool balanceHidden;
  final Object replayKey;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = SpendSenseTokens.of(context);
    final barColor = switch (status.severity) {
      BudgetAlertSeverity.ok => tokens.accent,
      BudgetAlertSeverity.warning => tokens.warning,
      BudgetAlertSeverity.exceeded => tokens.danger,
    };

    return TactileScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: tokens.surface,
          borderRadius: BorderRadius.circular(18),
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
                      fontSize: 14.5,
                    ),
                  ),
                ),
                Text(
                  '${status.utilizationPercent.toStringAsFixed(0)}%',
                  style: TextStyle(
                    color: barColor,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TweenAnimationBuilder<double>(
              tween: Tween(
                begin: 0.0,
                end: (status.utilizationPercent / 100.0).clamp(0.0, 1.0),
              ),
              duration: const Duration(milliseconds: 650),
              curve: Curves.easeOutCubic,
              builder: (context, animatedVal, _) => ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  minHeight: 8,
                  value: animatedVal,
                  color: barColor,
                  backgroundColor: tokens.surfaceAlt,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                AnimatedRollingNumber(
                  value: status.spentAmount,
                  hidden: balanceHidden,
                  replayKey: replayKey,
                  style: TextStyle(
                    color: tokens.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  ' of ${SpendSenseFormat.peso(status.budget.limitAmount, hidden: balanceHidden)} (${status.budget.period.wireValue})',
                  style: TextStyle(color: tokens.textSecondary, fontSize: 12),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
