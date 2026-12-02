import 'package:material_ui/material_ui.dart';
import 'package:spendsense/backend/spendsense_backend.dart';

import '../../controllers/spendsense_controller.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/formatters.dart';

/// Option 3 ("Forest Ledger") Dashboard — inspired by Reference Image 3:
/// warm editorial canvas, deep forest-green balance card with eye-hide toggle,
/// 4 rounded-square quick actions, and clean categorized transaction feed.
class ForestLedgerDashboard extends StatelessWidget {
  const ForestLedgerDashboard({
    super.key,
    required this.controller,
    required this.onOpenStudio,
    required this.onOpenSmsTools,
    required this.onLogTransaction,
    required this.onInspectTransaction,
    required this.onTapWallet,
  });

  final SpendSenseController controller;
  final VoidCallback onOpenStudio;
  final VoidCallback onOpenSmsTools;
  final ValueChanged<TransactionType> onLogTransaction;
  final ValueChanged<TransactionModel> onInspectTransaction;
  final ValueChanged<WalletModel> onTapWallet;

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 18) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final tokens = SpendSenseTokens.of(context);
    final dash = controller.dashboard;
    final totalBalance = dash?.totalBalance ?? 0.0;
    final inflow = dash?.periodInflow ?? 0.0;
    final outflow = dash?.periodOutflow ?? 0.0;
    final savingsRate =
        inflow > 0 ? ((inflow - outflow) / inflow * 100).clamp(-99, 100) : 0.0;

    return RefreshIndicator(
      onRefresh: () => controller.refreshAll(),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 115),
          children: [
            // Editorial greeting header (Ref Image 3)
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _greeting(),
                        style: TextStyle(
                          color: tokens.textPrimary,
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.4,
                        ),
                      ),
                      Text(
                        'Private, offline student finance',
                        style: TextStyle(
                          color: tokens.textSecondary,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
                StyleStudioPill(
                  controller: controller,
                  onOpenStudio: onOpenStudio,
                ),
              ],
            ),
            const SizedBox(height: 18),

            // Signature Deep Forest Green Balance Card (Ref Image 3)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [tokens.heroStart, tokens.heroEnd],
                ),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.shield_rounded,
                          color: Color(0xFF86EFAC),
                          size: 13,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Total Balance',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.82),
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(width: 6),
                      InkWell(
                        onTap: controller.toggleBalanceHidden,
                        child: Icon(
                          controller.balanceHidden
                              ? Icons.visibility_off_rounded
                              : Icons.visibility_rounded,
                          color: Colors.white.withValues(alpha: 0.78),
                          size: 17,
                        ),
                      ),
                      const Spacer(),
                      Icon(
                        Icons.bar_chart_rounded,
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: controller.balanceHidden
                            ? const Text(
                                '₱ ••••••',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 32,
                                  fontWeight: FontWeight.w800,
                                ),
                              )
                            : Text.rich(
                                TextSpan(
                                  children: [
                                    TextSpan(
                                      text: SpendSenseFormat.splitPesoWhole(
                                        totalBalance,
                                      ),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 32,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: -0.9,
                                      ),
                                    ),
                                    TextSpan(
                                      text: SpendSenseFormat.splitPesoCents(
                                        totalBalance,
                                      ),
                                      style: TextStyle(
                                        color: Colors.white
                                            .withValues(alpha: 0.65),
                                        fontSize: 21,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '${savingsRate >= 0 ? "▲" : "▼"} ${savingsRate.abs().toStringAsFixed(0)}%',
                              style: const TextStyle(
                                color: Color(0xFFA7F3D0),
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'saved ${SpendSenseFormat.periodLabel(controller.selectedPeriod).toLowerCase()}',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.68),
                              fontSize: 10.5,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            // Signature 4-button Rounded-Square Quick Action Row (Ref Image 3)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _EditorialActionButton(
                  icon: Icons.add_rounded,
                  label: 'Add Entry',
                  onTap: () => onLogTransaction(TransactionType.outflow),
                ),
                _EditorialActionButton(
                  icon: Icons.download_rounded,
                  label: 'Import SMS',
                  onTap: () => controller.importInboxSms(lookbackDays: 30),
                ),
                _EditorialActionButton(
                  icon: Icons.account_balance_wallet_outlined,
                  label: 'Wallets',
                  onTap: () => controller.setSelectedTab(2),
                ),
                _EditorialActionButton(
                  icon: Icons.sms_outlined,
                  label: 'SMS Test',
                  onTap: onOpenSmsTools,
                ),
              ],
            ),

            const SizedBox(height: 20),

            if (controller.transactions.isEmpty) ...[
              EmptyStatePreviewCard(
                controller: controller,
                onOpenSmsTools: onOpenSmsTools,
              ),
              const SizedBox(height: 16),
            ],

            // Compact horizontal wallet strip (tap to set opening balance)
            if (controller.wallets.isNotEmpty) ...[
              SizedBox(
                height: 44,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: controller.wallets.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final w = controller.wallets[index];
                    return ActionChip(
                      backgroundColor: tokens.surface,
                      side: BorderSide(color: tokens.border),
                      avatar: Icon(
                        SpendSenseFormat.walletIcon(w),
                        size: 16,
                        color: tokens.accent,
                      ),
                      label: Text(
                        '${w.name} • ${SpendSenseFormat.peso(w.balance, hidden: controller.balanceHidden)}',
                        style: TextStyle(
                          color: tokens.textPrimary,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      onPressed: () => onTapWallet(w),
                    );
                  },
                ),
              ),
              const SizedBox(height: 18),
            ],

            // Recent Transactions
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Recent Transactions',
                  style: TextStyle(
                    color: tokens.textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                TextButton(
                  onPressed: () => controller.setSelectedTab(3),
                  child: const Text('See all →'),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: tokens.surface,
                borderRadius: BorderRadius.circular(tokens.cardRadius),
                border: Border.all(color: tokens.border),
              ),
              child: controller.transactions.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        'No transactions yet.',
                        style: TextStyle(color: tokens.textSecondary),
                      ),
                    )
                  : Column(
                      children: [
                        for (final tx in controller.transactions.take(6))
                          SpendSenseTransactionTile(
                            transaction: tx,
                            walletName: controller.wallets
                                .where((w) => w.id == tx.walletId)
                                .map((w) => w.name)
                                .firstOrNull,
                            onTap: () => onInspectTransaction(tx),
                          ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EditorialActionButton extends StatelessWidget {
  const _EditorialActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = SpendSenseTokens.of(context);
    return Column(
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            width: 62,
            height: 62,
            decoration: BoxDecoration(
              color: tokens.surfaceAlt,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: tokens.border),
            ),
            child: Icon(icon, color: tokens.textPrimary, size: 24),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: TextStyle(
            color: tokens.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
