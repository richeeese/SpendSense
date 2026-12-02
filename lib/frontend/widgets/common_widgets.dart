import 'package:material_ui/material_ui.dart';
import 'package:spendsense/backend/spendsense_backend.dart';

import '../controllers/spendsense_controller.dart';
import '../theme/app_theme.dart';
import 'formatters.dart';
import 'frosted_glass.dart';

/// Compact pill button placed in the top bar of every screen so you can customize
/// the green color palette and toggle Light/Dark mode in one tap.
class StyleStudioPill extends StatelessWidget {
  const StyleStudioPill({
    super.key,
    required this.controller,
    required this.onOpenStudio,
    this.onDarkHero = false,
  });

  final SpendSenseController controller;
  final VoidCallback onOpenStudio;
  final bool onDarkHero;

  @override
  Widget build(BuildContext context) {
    final tokens = SpendSenseTokens.of(context);
    final fg = onDarkHero ? Colors.white : tokens.textPrimary;

    Widget pillContent = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.palette_rounded, size: 15, color: fg),
        const SizedBox(width: 5),
        Text(
          controller.style.name,
          style: TextStyle(
            color: fg,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );

    Widget modeIcon = Icon(
      controller.isDarkMode
          ? Icons.light_mode_rounded
          : Icons.dark_mode_rounded,
      size: 16,
      color: fg,
    );

    if (onDarkHero) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          TactileScale(
            onTap: onOpenStudio,
            child: FrostedGlassContainer(
              borderRadius: 20,
              blurSigma: 14,
              fillAlphaStart: 0.24,
              fillAlphaEnd: 0.10,
              borderAlpha: 0.30,
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
              child: pillContent,
            ),
          ),
          const SizedBox(width: 6),
          TactileScale(
            onTap: controller.toggleThemeMode,
            child: FrostedGlassContainer(
              borderRadius: 20,
              blurSigma: 14,
              fillAlphaStart: 0.24,
              fillAlphaEnd: 0.10,
              borderAlpha: 0.30,
              padding: const EdgeInsets.all(7),
              child: modeIcon,
            ),
          ),
        ],
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        TactileScale(
          onTap: onOpenStudio,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            decoration: BoxDecoration(
              color: tokens.surfaceAlt,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: tokens.border),
            ),
            child: pillContent,
          ),
        ),
        const SizedBox(width: 6),
        TactileScale(
          onTap: controller.toggleThemeMode,
          child: Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: tokens.surfaceAlt,
              shape: BoxShape.circle,
              border: Border.all(color: tokens.border),
            ),
            child: modeIcon,
          ),
        ),
      ],
    );
  }
}

/// Reusable transaction row cleanly styled by the active [SpendSenseTokens].
class SpendSenseTransactionTile extends StatelessWidget {
  const SpendSenseTransactionTile({
    super.key,
    required this.transaction,
    required this.onTap,
    this.walletName,
    this.dense = false,
  });

  final TransactionModel transaction;
  final VoidCallback onTap;
  final String? walletName;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final tokens = SpendSenseTokens.of(context);
    final isInflow = transaction.type == TransactionType.inflow;
    final catColor = SpendSenseFormat.categoryColor(transaction.category);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: dense ? 4 : 8,
          vertical: dense ? 8 : 10,
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: catColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                SpendSenseFormat.categoryIcon(transaction.category),
                color: catColor,
                size: 21,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          transaction.merchant,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: tokens.textPrimary,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (transaction.needsReview) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: tokens.warning.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'REVIEW',
                            style: TextStyle(
                              color: tokens.warning,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    [
                      transaction.category.displayName,
                      ?walletName,
                      SpendSenseFormat.shortDate(transaction.timestamp),
                    ].join(' • '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: tokens.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  SpendSenseFormat.peso(
                    isInflow ? transaction.amount : -transaction.amount,
                    signed: true,
                  ),
                  style: TextStyle(
                    color: isInflow ? tokens.inflow : tokens.textPrimary,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _sourceLabel(transaction.source),
                  style: TextStyle(
                    color: tokens.textSecondary,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _sourceLabel(TransactionSource source) => switch (source) {
    TransactionSource.smsAuto => 'SMS Auto',
    TransactionSource.smsInboxImport => 'Inbox Sync',
    TransactionSource.smsSimulated => 'Simulated',
    TransactionSource.manual => 'Manual',
  };
}

/// Helpful empty-state callout offering 1-tap Demo Student Data or Inbox SMS Import.
class EmptyStatePreviewCard extends StatelessWidget {
  const EmptyStatePreviewCard({
    super.key,
    required this.controller,
    required this.onOpenSmsTools,
  });

  final SpendSenseController controller;
  final VoidCallback onOpenSmsTools;

  @override
  Widget build(BuildContext context) {
    final tokens = SpendSenseTokens.of(context);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: tokens.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.auto_awesome_rounded, color: tokens.accent),
              const SizedBox(width: 8),
              Text(
                'Ready to populate your ledger',
                style: TextStyle(
                  color: tokens.textPrimary,
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Load realistic Filipino student demo data to preview all 4 UI styles with live charts, or scan your real SMS inbox offline.',
            style: TextStyle(
              color: tokens.textSecondary,
              fontSize: 13,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: controller.busy
                    ? null
                    : () => controller.loadDemoStudentData(),
                icon: const Icon(Icons.bolt_rounded, size: 18),
                label: Text(
                  controller.busy ? 'Loading...' : 'Load Demo Student Data',
                ),
              ),
              OutlinedButton.icon(
                onPressed: onOpenSmsTools,
                icon: const Icon(Icons.sms_rounded, size: 18),
                label: const Text('SMS Tools & Import'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
