import 'package:material_ui/material_ui.dart';
import 'package:spendsense/backend/spendsense_backend.dart';

import '../controllers/spendsense_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/animated_rolling_number.dart';
import '../widgets/common_widgets.dart';
import '../widgets/formatters.dart';
import '../widgets/frosted_glass.dart';

/// Emerald Glass Multi-Wallet Management screen (Cash, GCash, Maya, GrabPay, Bank + custom)
/// with frosted combined-balance hero, hide-balance toggle, rolling counts, and tap-to-set balance.
class WalletsScreen extends StatelessWidget {
  const WalletsScreen({
    super.key,
    required this.controller,
    required this.onOpenStudio,
    required this.onTapWallet,
    required this.onCreateWallet,
    required this.onOpenSmsTools,
    required this.onOpenDiagnostics,
  });

  final SpendSenseController controller;
  final VoidCallback onOpenStudio;
  final ValueChanged<WalletModel> onTapWallet;
  final VoidCallback onCreateWallet;
  final VoidCallback onOpenSmsTools;
  final VoidCallback onOpenDiagnostics;

  @override
  Widget build(BuildContext context) {
    final tokens = SpendSenseTokens.of(context);
    final wallets = controller.wallets;
    final totalBalance = controller.dashboard?.totalBalance ?? 0.0;
    final replayKey = 'wallets_${controller.tabVisitCount}';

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
                      padding: const EdgeInsets.fromLTRB(18, 10, 18, 10),
                      child: Row(
                        children: [
                          const Text(
                            'Wallets',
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

                    // Frosted Combined Balance Card
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 4, 18, 22),
                      child: FrostedGlassContainer(
                        borderRadius: 24,
                        blurSigma: 18,
                        fillAlphaStart: 0.26,
                        fillAlphaEnd: 0.10,
                        borderAlpha: 0.34,
                        padding: const EdgeInsets.all(18),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        'Combined Funds',
                                        style: TextStyle(
                                          color: Colors.white
                                              .withValues(alpha: 0.80),
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      TactileScale(
                                        onTap: controller.toggleBalanceHidden,
                                        child: Icon(
                                          controller.balanceHidden
                                              ? Icons.visibility_off_rounded
                                              : Icons.visibility_rounded,
                                          size: 16,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  AnimatedRollingNumber(
                                    value: totalBalance,
                                    hidden: controller.balanceHidden,
                                    replayKey: replayKey,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 28,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: -0.6,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            TactileScale(
                              onTap: onCreateWallet,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.add_rounded,
                                      size: 18,
                                      color: tokens.heroStart,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      'Add',
                                      style: TextStyle(
                                        color: tokens.heroStart,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Rounded Sheet Top
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                      decoration: BoxDecoration(
                        color: tokens.canvas,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(30),
                        ),
                      ),
                      child: Text(
                        'Tap any wallet card to set its opening balance',
                        style: TextStyle(
                          color: tokens.textSecondary,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          SliverPadding(
            padding: const EdgeInsets.fromLTRB(18, 6, 18, 120),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                for (var i = 0; i < wallets.length; i++) ...[
                  StaggeredFadeSlide(
                    index: i,
                    child: _WalletCardTile(
                      wallet: wallets[i],
                      balanceHidden: controller.balanceHidden,
                      replayKey: '${replayKey}_w_${wallets[i].id}',
                      onTap: () => onTapWallet(wallets[i]),
                      onDelete: wallets[i].isDefault
                          ? null
                          : () => controller.deleteWallet(wallets[i].id),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                const SizedBox(height: 8),

                // Quick SMS & Privacy Utilities Card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: tokens.surface,
                    borderRadius: BorderRadius.circular(tokens.cardRadius),
                    border: Border.all(color: tokens.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'SMS Auto-Sync & Security',
                        style: TextStyle(
                          color: tokens.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Wallets sync automatically when GCash, Maya, GrabPay, GoTyme, or bank SMS arrive.',
                        style: TextStyle(
                          color: tokens.textSecondary,
                          fontSize: 12.5,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          FilledButton.tonalIcon(
                            onPressed: onOpenSmsTools,
                            icon: const Icon(Icons.sms_rounded, size: 17),
                            label: const Text('SMS Simulator & Import'),
                          ),
                          OutlinedButton.icon(
                            onPressed: onOpenDiagnostics,
                            icon: const Icon(Icons.shield_rounded, size: 17),
                            label: const Text('Encryption Diagnostics'),
                          ),
                        ],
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

class _WalletCardTile extends StatelessWidget {
  const _WalletCardTile({
    required this.wallet,
    required this.balanceHidden,
    required this.replayKey,
    required this.onTap,
    this.onDelete,
  });

  final WalletModel wallet;
  final bool balanceHidden;
  final Object replayKey;
  final VoidCallback onTap;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final gradientColors = SpendSenseFormat.walletGradient(wallet);

    return TactileScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: gradientColors,
          ),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
          boxShadow: [
            BoxShadow(
              color: gradientColors.first.withValues(alpha: 0.22),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    SpendSenseFormat.walletIcon(wallet),
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        wallet.name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        wallet.type.wireValue,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.76),
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                if (onDelete != null)
                  IconButton(
                    onPressed: onDelete,
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      color: Colors.white70,
                      size: 20,
                    ),
                  )
                else
                  Icon(
                    Icons.edit_rounded,
                    color: Colors.white.withValues(alpha: 0.72),
                    size: 18,
                  ),
              ],
            ),
            const SizedBox(height: 16),
            AnimatedRollingNumber(
              value: wallet.balance,
              hidden: balanceHidden,
              replayKey: replayKey,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 25,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
