import 'package:material_ui/material_ui.dart';
import 'package:spendsense/backend/spendsense_backend.dart';

import '../../controllers/spendsense_controller.dart';
import '../../theme/app_theme.dart';
import '../../widgets/charts/cash_flow_bar_chart.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/formatters.dart';

/// Option 2 ("Lime Aura") Dashboard — inspired by Reference Image 2:
/// glowing lime-green top radial aura, translucent forest glass cards, striped progress bars
/// with bold percentages, and dual inflow/outflow highlights.
class LimeAuraDashboard extends StatelessWidget {
  const LimeAuraDashboard({
    super.key,
    required this.controller,
    required this.onOpenStudio,
    required this.onOpenSmsTools,
    required this.onLogTransaction,
    required this.onInspectTransaction,
    required this.onTapWallet,
    required this.onAddBudget,
  });

  final SpendSenseController controller;
  final VoidCallback onOpenStudio;
  final VoidCallback onOpenSmsTools;
  final ValueChanged<TransactionType> onLogTransaction;
  final ValueChanged<TransactionModel> onInspectTransaction;
  final ValueChanged<WalletModel> onTapWallet;
  final VoidCallback onAddBudget;

  @override
  Widget build(BuildContext context) {
    final tokens = SpendSenseTokens.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dash = controller.dashboard;
    final totalBalance = dash?.totalBalance ?? 0.0;
    final inflow = dash?.periodInflow ?? 0.0;
    final outflow = dash?.periodOutflow ?? 0.0;

    return Stack(
      children: [
        // Signature top-right Lime Aura glow (Ref Image 2)
        Positioned(
          top: -90,
          right: -60,
          child: Container(
            width: 320,
            height: 280,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  const Color(0xFFA3E635).withValues(alpha: isDark ? 0.50 : 0.34),
                  const Color(0xFF4D7C0F).withValues(alpha: isDark ? 0.22 : 0.10),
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
                // Header
                Row(
                  children: [
                    Text(
                      'SpendSense',
                      style: TextStyle(
                        color: tokens.textPrimary,
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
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

                // Top Frosted Total Balance Glass Card (Ref Image 2 top card)
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: tokens.surface.withValues(alpha: isDark ? 0.80 : 0.92),
                    borderRadius: BorderRadius.circular(tokens.cardRadius),
                    border: Border.all(color: tokens.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: tokens.accent.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(
                              Icons.account_balance_wallet_rounded,
                              color: tokens.accent,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'All Student Accounts',
                                  style: TextStyle(
                                    color: tokens.textPrimary,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  '${controller.wallets.length} Wallets • Offline Encrypted',
                                  style: TextStyle(
                                    color: tokens.textSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              GestureDetector(
                                onTap: controller.toggleBalanceHidden,
                                child: Text(
                                  SpendSenseFormat.peso(
                                    totalBalance,
                                    hidden: controller.balanceHidden,
                                  ),
                                  style: TextStyle(
                                    color: tokens.textPrimary,
                                    fontSize: 19,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              Text(
                                'Total',
                                style: TextStyle(
                                  color: tokens.textSecondary,
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: _AuraMiniMetric(
                              label: 'Money In',
                              value: SpendSenseFormat.peso(inflow),
                              accent: tokens.inflow,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _AuraMiniMetric(
                              label: 'Money Out',
                              value: SpendSenseFormat.peso(outflow),
                              accent: tokens.outflow,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                // Pill Action Toggle Row (matching Fixed Amount / Percentage pill row in Ref 2)
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () =>
                            onLogTransaction(TransactionType.outflow),
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: const Text('Log Expense'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton.tonalIcon(
                        onPressed: onOpenSmsTools,
                        icon: const Icon(Icons.sms_rounded, size: 17),
                        label: const Text('SMS Sync'),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                if (controller.wallets.isNotEmpty) ...[
                  SizedBox(
                    height: 40,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: controller.wallets.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, idx) {
                        final w = controller.wallets[idx];
                        return ActionChip(
                          backgroundColor: tokens.surface,
                          side: BorderSide(color: tokens.border),
                          label: Text(
                            '${w.name} • ${SpendSenseFormat.peso(w.balance, hidden: controller.balanceHidden)}',
                            style: TextStyle(
                              color: tokens.textPrimary,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          onPressed: () => onTapWallet(w),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 14),
                ],

                if (controller.transactions.isEmpty) ...[
                  EmptyStatePreviewCard(
                    controller: controller,
                    onOpenSmsTools: onOpenSmsTools,
                  ),
                  const SizedBox(height: 16),
                ],

                // Signature Striped-Progress Budget Split Cards (Ref Image 2 left screen!)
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
                      onPressed: onAddBudget,
                      icon: const Icon(Icons.add_rounded, size: 16),
                      label: const Text('Add'),
                    ),
                  ],
                ),

                if (controller.budgetStatuses.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: tokens.surface,
                      borderRadius: BorderRadius.circular(tokens.cardRadius),
                      border: Border.all(color: tokens.border),
                    ),
                    child: Text(
                      'Tap "Add" to create a Weekly Allowance or Food budget with striped threshold tracking.',
                      style: TextStyle(color: tokens.textSecondary),
                    ),
                  )
                else
                  for (var i = 0; i < controller.budgetStatuses.length; i++) ...[
                    _StripedBudgetGlassCard(
                      status: controller.budgetStatuses[i],
                      barColor: i.isEven ? tokens.accent : tokens.accentSecondary,
                    ),
                    const SizedBox(height: 12),
                  ],

                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Recent Activity',
                      style: TextStyle(
                        color: tokens.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    TextButton(
                      onPressed: () => controller.setSelectedTab(3),
                      child: const Text('See Ledger'),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: tokens.surface.withValues(alpha: isDark ? 0.80 : 0.96),
                    borderRadius: BorderRadius.circular(tokens.cardRadius),
                    border: Border.all(color: tokens.border),
                  ),
                  child: Column(
                    children: [
                      for (final tx in controller.transactions.take(5))
                        SpendSenseTransactionTile(
                          transaction: tx,
                          dense: true,
                          onTap: () => onInspectTransaction(tx),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _AuraMiniMetric extends StatelessWidget {
  const _AuraMiniMetric({
    required this.label,
    required this.value,
    required this.accent,
  });

  final String label;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final tokens = SpendSenseTokens.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: tokens.surfaceAlt,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: accent,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(color: tokens.textSecondary, fontSize: 11.5),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              color: tokens.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _StripedBudgetGlassCard extends StatelessWidget {
  const _StripedBudgetGlassCard({
    required this.status,
    required this.barColor,
  });

  final BudgetStatusModel status;
  final Color barColor;

  @override
  Widget build(BuildContext context) {
    final tokens = SpendSenseTokens.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pct = status.utilizationPercent.clamp(0, 999);
    final effectiveColor = status.severity == BudgetAlertSeverity.exceeded
        ? tokens.danger
        : status.severity == BudgetAlertSeverity.warning
            ? tokens.warning
            : barColor;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: tokens.surface.withValues(alpha: isDark ? 0.80 : 0.96),
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: tokens.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: tokens.surfaceAlt,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  status.budget.category != null
                      ? SpendSenseFormat.categoryIcon(status.budget.category!)
                      : Icons.pie_chart_rounded,
                  size: 18,
                  color: effectiveColor,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  status.budget.name,
                  style: TextStyle(
                    color: tokens.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                SpendSenseFormat.peso(status.budget.limitAmount),
                style: TextStyle(
                  color: tokens.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          StripedProgressBar(
            fraction: status.utilizationPercent / 100.0,
            fillColor: effectiveColor,
            trackColor: tokens.surfaceAlt,
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Spent: ${SpendSenseFormat.peso(status.spentAmount)}',
                      style: TextStyle(
                        color: tokens.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Remaining: ${SpendSenseFormat.peso(status.remainingAmount)}',
                      style: TextStyle(
                        color: tokens.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '${pct.toStringAsFixed(0)}%',
                style: TextStyle(
                  color: tokens.textPrimary,
                  fontSize: 32,
                  fontWeight: FontWeight.w300,
                  letterSpacing: -1.0,
                  height: 1.0,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
