import 'package:material_ui/material_ui.dart';
import 'package:spendsense/backend/spendsense_backend.dart';

import '../../controllers/spendsense_controller.dart';
import '../../theme/app_theme.dart';
import '../../widgets/charts/minty_mascot_painter.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/formatters.dart';

/// Option 4 ("Minty Mascot") Dashboard — inspired by Reference Image 4:
/// playful student budget companion with weekday pill calendar strip,
/// expressive green geometric mascot reacting to budget status, speech bubble, and cream cards.
class MintyMascotDashboard extends StatelessWidget {
  const MintyMascotDashboard({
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

  String _mascotSpeech(
    BudgetAlertSeverity mood,
    DashboardSummaryModel? dash,
  ) {
    final budgets = controller.budgetStatuses;
    if (dash == null || dash.totalTransactionCount == 0) {
      return 'HI! TAP "LOAD DEMO DATA" OR IMPORT YOUR SMS SO WE CAN TRACK YOUR BAON!';
    }
    return switch (mood) {
      BudgetAlertSeverity.ok => budgets.isNotEmpty
          ? 'GOOD JOB! ${SpendSenseFormat.peso(budgets.first.remainingAmount)} LEFT IN "${budgets.first.budget.name.toUpperCase()}"!'
          : 'AWESOME! YOU HAVE ${SpendSenseFormat.peso(dash.totalBalance)} READY ACROSS YOUR WALLETS!',
      BudgetAlertSeverity.warning =>
        'HEADS UP! YOU ARE CLOSE TO YOUR BUDGET LIMIT — PACE YOUR SPENDING TODAY!',
      BudgetAlertSeverity.exceeded =>
        'WHOA! A BUDGET ENVELOPE WAS EXCEEDED. LET\'S CHECK ANALYTICS TOGETHER!',
    };
  }

  @override
  Widget build(BuildContext context) {
    final tokens = SpendSenseTokens.of(context);
    final dash = controller.dashboard;
    final mood = controller.overallBudgetSeverity;
    final now = DateTime.now();

    return RefreshIndicator(
      onRefresh: () => controller.refreshAll(),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 120),
          children: [
            // Bold friendly greeting header (Ref Image 4)
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Hey, Student!',
                    style: TextStyle(
                      color: tokens.textPrimary,
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.6,
                    ),
                  ),
                ),
                StyleStudioPill(
                  controller: controller,
                  onOpenStudio: onOpenStudio,
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Horizontal Week Strip (Ref Image 4 signature!)
            _WeekCalendarStrip(today: now),
            const SizedBox(height: 16),

            // Mascot Hero Companion Row + Comic Speech Bubble
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: tokens.surface,
                borderRadius: BorderRadius.circular(tokens.cardRadius),
                border: Border.all(color: tokens.border),
              ),
              child: Column(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      MintyMascotWidget(
                        mood: mood,
                        shape: MascotShape.pentagon,
                        size: 94,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            MascotSpeechBubble(
                              text: _mascotSpeech(mood, dash),
                              backgroundColor: tokens.surfaceAlt,
                              textColor: tokens.textPrimary,
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                GestureDetector(
                                  onTap: controller.toggleBalanceHidden,
                                  child: Text(
                                    SpendSenseFormat.peso(
                                      dash?.totalBalance ?? 0.0,
                                      hidden: controller.balanceHidden,
                                    ),
                                    style: TextStyle(
                                      color: tokens.textPrimary,
                                      fontSize: 22,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                                const Spacer(),
                                IconButton.filledTonal(
                                  onPressed: () =>
                                      onLogTransaction(TransactionType.outflow),
                                  icon: const Icon(Icons.add_rounded, size: 18),
                                  tooltip: 'Quick Log',
                                ),
                                const SizedBox(width: 4),
                                IconButton.filledTonal(
                                  onPressed: onOpenSmsTools,
                                  icon: const Icon(Icons.sms_rounded, size: 18),
                                  tooltip: 'SMS Tools',
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            if (controller.transactions.isEmpty) ...[
              EmptyStatePreviewCard(
                controller: controller,
                onOpenSmsTools: onOpenSmsTools,
              ),
              const SizedBox(height: 16),
            ],

            // Quick Wallet Chips
            SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: controller.wallets.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final w = controller.wallets[index];
                  return ActionChip(
                    backgroundColor: tokens.surfaceAlt,
                    side: BorderSide(color: tokens.border),
                    label: Text(
                      '${w.name}: ${SpendSenseFormat.peso(w.balance, hidden: controller.balanceHidden)}',
                      style: TextStyle(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                    ),
                    onPressed: () => onTapWallet(w),
                  );
                },
              ),
            ),

            const SizedBox(height: 16),

            // Habit-style Expense Cards (Ref Image 4 list card styling)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Today\'s Money Moves',
                  style: TextStyle(
                    color: tokens.textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                TextButton(
                  onPressed: () => controller.setSelectedTab(3),
                  child: const Text('All Moves'),
                ),
              ],
            ),
            const SizedBox(height: 6),
            for (final tx in controller.transactions.take(6)) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: tokens.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: tokens.border),
                ),
                child: SpendSenseTransactionTile(
                  transaction: tx,
                  walletName: controller.wallets
                      .where((w) => w.id == tx.walletId)
                      .map((w) => w.name)
                      .firstOrNull,
                  onTap: () => onInspectTransaction(tx),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _WeekCalendarStrip extends StatelessWidget {
  const _WeekCalendarStrip({required this.today});
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final tokens = SpendSenseTokens.of(context);
    const weekdays = ['MO', 'TU', 'WE', 'TH', 'FR', 'SA', 'SU'];
    final monday = today.subtract(Duration(days: today.weekday - 1));

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (var i = 0; i < 7; i++)
          Builder(
            builder: (context) {
              final d = monday.add(Duration(days: i));
              final isToday = d.day == today.day && d.month == today.month;
              return Container(
                width: 44,
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: isToday ? tokens.navSurface : Colors.transparent,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  children: [
                    Text(
                      weekdays[i],
                      style: TextStyle(
                        color: isToday
                            ? Colors.white.withValues(alpha: 0.78)
                            : tokens.textSecondary,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${d.day}',
                      style: TextStyle(
                        color: isToday ? Colors.white : tokens.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
      ],
    );
  }
}
