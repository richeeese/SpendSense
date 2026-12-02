import 'package:material_ui/material_ui.dart';
import 'package:spendsense/backend/spendsense_backend.dart';

import '../../controllers/spendsense_controller.dart';
import '../../theme/app_theme.dart';
import '../../widgets/animated_rolling_number.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/formatters.dart';
import '../../widgets/frosted_glass.dart';
import '../../widgets/spendsense_logo.dart';
import '../../widgets/swipeable_wallet_stack.dart';

/// Unified Emerald Glass Dashboard featuring:
/// - Custom Money + Brain SpendSense logo & Color Palette Studio pill
/// - Explicit Hide/Show Balance eye toggle
/// - Random rolling count-up numbers on tab entry
/// - Swipeable, infinitely-looping frosted glass stacked wallet cards (GCash → ... → GCash)
/// - Tactile quick actions & staggered transaction rows
class EmeraldGlassDashboard extends StatelessWidget {
  const EmeraldGlassDashboard({
    super.key,
    required this.controller,
    required this.onOpenStudio,
    required this.onOpenSmsTools,
    required this.onLogTransaction,
    required this.onInspectTransaction,
    required this.onTapWallet,
    this.onReplayWelcome,
  });

  final SpendSenseController controller;
  final VoidCallback onOpenStudio;
  final VoidCallback onOpenSmsTools;
  final ValueChanged<TransactionType> onLogTransaction;
  final ValueChanged<TransactionModel> onInspectTransaction;
  final ValueChanged<WalletModel> onTapWallet;
  final VoidCallback? onReplayWelcome;

  @override
  Widget build(BuildContext context) {
    final tokens = SpendSenseTokens.of(context);
    final dash = controller.dashboard;
    final totalBalance = dash?.totalBalance ?? 0.0;
    final net = dash?.netCashFlow ?? 0.0;
    final replayKey = 'dash_${controller.tabVisitCount}';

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
                    // Top bar: Tappable Brain+Money Logo (replays welcome) + Palette Pill
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 10, 18, 6),
                      child: Row(
                        children: [
                          TactileScale(
                            onTap: onReplayWelcome,
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SpendSenseLogo(size: 38),
                                SizedBox(width: 10),
                                Text.rich(
                                  TextSpan(
                                    children: [
                                      TextSpan(
                                        text: 'Spend',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 17,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: -0.3,
                                        ),
                                      ),
                                      TextSpan(
                                        text: 'Sense',
                                        style: TextStyle(
                                          color: Color(0xFF6EE7B7),
                                          fontSize: 17,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: -0.3,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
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

                    const SizedBox(height: 12),

                    // Total Balance label + Explicit Hide/Show Balance Eye Toggle
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Total Balance',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.78),
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 6),
                        TactileScale(
                          onTap: controller.toggleBalanceHidden,
                          child: Container(
                            padding: const EdgeInsets.all(5),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.16),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.24),
                              ),
                            ),
                            child: Icon(
                              controller.balanceHidden
                                  ? Icons.visibility_off_rounded
                                  : Icons.visibility_rounded,
                              size: 14,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),

                    // Animated Rolling Total Balance
                    GestureDetector(
                      onTap: controller.toggleBalanceHidden,
                      child: AnimatedRollingNumber(
                        value: totalBalance,
                        hidden: controller.balanceHidden,
                        splitCents: true,
                        replayKey: replayKey,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 38,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -1.1,
                        ),
                        centsStyle: TextStyle(
                          color: Colors.white.withValues(alpha: 0.56),
                          fontSize: 27,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Pronounced Frosted Glass Trend Pill
                    FrostedGlassContainer(
                      borderRadius: 22,
                      blurSigma: 14,
                      fillAlphaStart: 0.22,
                      fillAlphaEnd: 0.08,
                      borderAlpha: 0.28,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            net >= 0
                                ? Icons.trending_up_rounded
                                : Icons.trending_down_rounded,
                            size: 15,
                            color: const Color(0xFFA7F3D0),
                          ),
                          const SizedBox(width: 6),
                          AnimatedRollingNumber(
                            value: net,
                            signed: true,
                            hidden: controller.balanceHidden,
                            replayKey: '${replayKey}_net',
                            suffix:
                                ' ${SpendSenseFormat.periodLabel(controller.selectedPeriod).toLowerCase()}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Swipeable, Infinitely-Looping Frosted Wallet Card Deck
                    SwipeableWalletStack(
                      wallets: controller.wallets,
                      balanceHidden: controller.balanceHidden,
                      replayKey: replayKey,
                      onTapWallet: onTapWallet,
                    ),

                    const SizedBox(height: 16),

                    // Crisp rounded lower sheet transition + quick actions
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(18, 20, 18, 12),
                      decoration: BoxDecoration(
                        color: tokens.canvas,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(30),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: _GlassActionPill(
                              icon: Icons.south_west_rounded,
                              label: 'Inflow',
                              onTap: () =>
                                  onLogTransaction(TransactionType.inflow),
                            ),
                          ),
                          const SizedBox(width: 10),
                          TactileScale(
                            onTap: onOpenSmsTools,
                            child: Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: tokens.surface,
                                shape: BoxShape.circle,
                                border: Border.all(color: tokens.border),
                                boxShadow: [
                                  BoxShadow(
                                    color: tokens.accent.withValues(alpha: 0.14),
                                    blurRadius: 12,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Icon(
                                Icons.sms_rounded,
                                color: tokens.accent,
                                size: 20,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _GlassActionPill(
                              icon: Icons.north_east_rounded,
                              label: 'Expense',
                              onTap: () =>
                                  onLogTransaction(TransactionType.outflow),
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

          // Lower sheet content
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 120),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                if (controller.transactions.isEmpty) ...[
                  EmptyStatePreviewCard(
                    controller: controller,
                    onOpenSmsTools: onOpenSmsTools,
                  ),
                  const SizedBox(height: 16),
                ],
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
                      child: const Text('View All'),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: tokens.surface,
                    borderRadius: BorderRadius.circular(tokens.cardRadius),
                    border: Border.all(color: tokens.border),
                  ),
                  child: controller.transactions.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.all(18),
                          child: Text(
                            'Transactions auto-captured via SMS or logged manually will appear here.',
                            style: TextStyle(color: tokens.textSecondary),
                          ),
                        )
                      : Column(
                          children: [
                            for (var i = 0;
                                i < controller.transactions.take(6).length;
                                i++)
                              StaggeredFadeSlide(
                                index: i,
                                child: SpendSenseTransactionTile(
                                  transaction: controller.transactions[i],
                                  walletName: controller.wallets
                                      .where(
                                        (w) =>
                                            w.id ==
                                            controller.transactions[i].walletId,
                                      )
                                      .map((w) => w.name)
                                      .firstOrNull,
                                  onTap: () => onInspectTransaction(
                                    controller.transactions[i],
                                  ),
                                ),
                              ),
                          ],
                        ),
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

class _GlassActionPill extends StatelessWidget {
  const _GlassActionPill({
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
    return TactileScale(
      onTap: onTap,
      child: Container(
        height: 48,
        decoration: BoxDecoration(
          color: tokens.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: tokens.border),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 17, color: tokens.accent),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: tokens.textPrimary,
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
