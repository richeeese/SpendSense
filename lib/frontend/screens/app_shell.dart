import 'package:material_ui/material_ui.dart';
import 'package:spendsense/backend/spendsense_backend.dart';

import '../controllers/spendsense_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/frosted_glass.dart';
import '../widgets/modals/budget_modal.dart';
import '../widgets/modals/manual_transaction_sheet.dart';
import '../widgets/modals/sms_tools_sheet.dart';
import '../widgets/modals/style_studio_sheet.dart';
import '../widgets/modals/transaction_detail_sheet.dart';
import '../widgets/modals/wallet_modals.dart';
import '../widgets/welcome_splash_overlay.dart';
import 'analytics/emerald_glass_analytics.dart';
import 'dashboards/emerald_glass_dashboard.dart';
import 'ledger_screen.dart';
import 'onboarding_preview_screen.dart';
import 'wallets_screen.dart';

/// Root SpendSense application shell unified around the Emerald Glass layout,
/// with genuine frosted-glass floating pill navigation, color palette studio,
/// and a fast welcoming app-opening animation.
class SpendSenseAppShell extends StatefulWidget {
  const SpendSenseAppShell({super.key, required this.controller});

  final SpendSenseController controller;

  @override
  State<SpendSenseAppShell> createState() => _SpendSenseAppShellState();
}

class _SpendSenseAppShellState extends State<SpendSenseAppShell> {
  int _lastToastSeq = 0;
  bool _showWelcome = true;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onControllerUpdate);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerUpdate);
    super.dispose();
  }

  void _onControllerUpdate() {
    final c = widget.controller;
    if (c.toastSequence != _lastToastSeq && c.latestToast != null && mounted) {
      _lastToastSeq = c.toastSequence;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(c.latestToast!)));
    }
  }

  void _openStudio() {
    showStyleStudioSheet(
      context: context,
      controller: widget.controller,
      onPreviewOnboarding: () {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => OnboardingPreviewScreen(
              controller: widget.controller,
            ),
          ),
        );
      },
      onOpenSmsTools: _openSmsTools,
      onOpenDiagnostics: _openDiagnostics,
    );
  }

  void _openSmsTools() {
    showSmsToolsSheet(context: context, controller: widget.controller);
  }

  void _openDiagnostics() {
    showDiagnosticsSheet(context: context, controller: widget.controller);
  }

  void _openManualLog([TransactionType type = TransactionType.outflow]) {
    showManualTransactionSheet(
      context: context,
      controller: widget.controller,
      initialType: type,
    );
  }

  void _inspectTransaction(TransactionModel tx) {
    showTransactionDetailSheet(
      context: context,
      controller: widget.controller,
      transaction: tx,
    );
  }

  void _editWalletBalance(WalletModel wallet) {
    showSetWalletBalanceDialog(
      context: context,
      controller: widget.controller,
      wallet: wallet,
    );
  }

  void _createWallet() {
    showCreateWalletSheet(context: context, controller: widget.controller);
  }

  void _upsertBudget(BudgetModel? existing) {
    showBudgetModal(
      context: context,
      controller: widget.controller,
      existing: existing,
    );
  }

  Widget _buildActiveScreen() {
    final c = widget.controller;
    if (c.loading && c.dashboard == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return switch (c.selectedTab) {
      0 => EmeraldGlassDashboard(
        controller: c,
        onOpenStudio: _openStudio,
        onOpenSmsTools: _openSmsTools,
        onLogTransaction: _openManualLog,
        onInspectTransaction: _inspectTransaction,
        onTapWallet: _editWalletBalance,
        onReplayWelcome: () => setState(() => _showWelcome = true),
      ),
      1 => EmeraldGlassAnalytics(
        controller: c,
        onOpenStudio: _openStudio,
        onUpsertBudget: _upsertBudget,
      ),
      2 => WalletsScreen(
        controller: c,
        onOpenStudio: _openStudio,
        onTapWallet: _editWalletBalance,
        onCreateWallet: _createWallet,
        onOpenSmsTools: _openSmsTools,
        onOpenDiagnostics: _openDiagnostics,
      ),
      _ => LedgerScreen(
        controller: c,
        onOpenStudio: _openStudio,
        onInspectTransaction: _inspectTransaction,
        onLogTransaction: _openManualLog,
        onOpenSmsTools: _openSmsTools,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final c = widget.controller;

        return Scaffold(
          extendBody: true,
          body: Stack(
            children: [
              _buildActiveScreen(),

              // Pronounced Frosted-Glass Floating Pill Bottom Navigation Bar
              Align(
                alignment: Alignment.bottomCenter,
                child: SafeArea(
                  top: false,
                  child: _EmeraldFrostedPillNav(
                    selectedIndex: c.selectedTab,
                    onSelect: c.setSelectedTab,
                    onAdd: _openManualLog,
                  ),
                ),
              ),

              // Welcoming App-Opening Animation Overlay
              if (_showWelcome)
                Positioned.fill(
                  child: WelcomeSplashOverlay(
                    onFinished: () {
                      if (mounted) {
                        setState(() => _showWelcome = false);
                      }
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// Emerald Glass floating frosted pill bottom navigation bar with a centered,
/// enlarged, protruding manual log transaction button.
class _EmeraldFrostedPillNav extends StatelessWidget {
  const _EmeraldFrostedPillNav({
    required this.selectedIndex,
    required this.onSelect,
    required this.onAdd,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final VoidCallback onAdd;

  Widget _navItem(
    SpendSenseTokens tokens, {
    required int index,
    required IconData icon,
    required String label,
  }) {
    final active = selectedIndex == index;
    return TactileScale(
      onTap: () => onSelect(index),
      pressedScale: 0.90,
      child: Tooltip(
        message: label,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          width: 48,
          height: 44,
          decoration: BoxDecoration(
            color: active ? tokens.navActive : Colors.transparent,
            borderRadius: BorderRadius.circular(22),
            boxShadow: active
                ? [
                    BoxShadow(
                      color: tokens.navActive.withValues(alpha: 0.40),
                      blurRadius: 12,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : null,
          ),
          child: Icon(
            icon,
            color: active ? Colors.white : Colors.white60,
            size: 22,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = SpendSenseTokens.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          FrostedGlassContainer(
            borderRadius: 34,
            blurSigma: 22,
            tintColor: tokens.navSurface,
            fillAlphaStart: 0.86,
            fillAlphaEnd: 0.72,
            borderAlpha: 0.24,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _navItem(
                  tokens,
                  index: 0,
                  icon: Icons.home_rounded,
                  label: 'Home',
                ),
                _navItem(
                  tokens,
                  index: 1,
                  icon: Icons.pie_chart_rounded,
                  label: 'Expenses',
                ),
                // Spacer reserved for the protruding center manual log button
                const SizedBox(width: 62),
                _navItem(
                  tokens,
                  index: 2,
                  icon: Icons.account_balance_wallet_rounded,
                  label: 'Wallets',
                ),
                _navItem(
                  tokens,
                  index: 3,
                  icon: Icons.receipt_long_rounded,
                  label: 'Ledger',
                ),
              ],
            ),
          ),

          // Centered, enlarged & protruding Manual Log Transaction button
          Positioned(
            top: -16,
            child: TactileScale(
              onTap: onAdd,
              pressedScale: 0.90,
              child: Tooltip(
                message: 'Log Transaction',
                child: Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        tokens.accentSecondary,
                        tokens.accent,
                        tokens.heroStart,
                      ],
                    ),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.55),
                      width: 2.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: tokens.accent.withValues(alpha: 0.50),
                        blurRadius: 18,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.add_rounded,
                    color: Colors.white,
                    size: 30,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
