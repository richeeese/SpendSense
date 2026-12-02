import 'package:material_ui/material_ui.dart';
import 'package:spendsense/backend/spendsense_backend.dart';

import '../../controllers/spendsense_controller.dart';
import '../../theme/app_theme.dart';
import '../formatters.dart';
import 'manual_transaction_sheet.dart';

/// Inspects a transaction, decrypts its hardware-backed AES-256-GCM raw SMS on demand,
/// and provides 1-tap Review/Edit or Delete actions.
Future<void> showTransactionDetailSheet({
  required BuildContext context,
  required SpendSenseController controller,
  required TransactionModel transaction,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _TransactionDetailContent(
      parentContext: context,
      controller: controller,
      transaction: transaction,
    ),
  );
}

class _TransactionDetailContent extends StatefulWidget {
  const _TransactionDetailContent({
    required this.parentContext,
    required this.controller,
    required this.transaction,
  });

  final BuildContext parentContext;
  final SpendSenseController controller;
  final TransactionModel transaction;

  @override
  State<_TransactionDetailContent> createState() =>
      _TransactionDetailContentState();
}

class _TransactionDetailContentState extends State<_TransactionDetailContent> {
  String? _decryptedSms;
  bool _loadingSms = false;

  @override
  void initState() {
    super.initState();
    if (widget.transaction.hasEncryptedRawSms ||
        widget.transaction.rawSmsPreview != null) {
      _decrypt();
    }
  }

  Future<void> _decrypt() async {
    setState(() => _loadingSms = true);
    final raw = await widget.controller.decryptRawSms(widget.transaction.id);
    if (!mounted) return;
    setState(() {
      _decryptedSms = raw;
      _loadingSms = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final tokens = SpendSenseTokens.of(context);
    final tx = widget.transaction;
    final isInflow = tx.type == TransactionType.inflow;
    final walletName = widget.controller.wallets
        .where((w) => w.id == tx.walletId)
        .map((w) => w.name)
        .firstOrNull;

    return Container(
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(color: tokens.border),
      ),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: tokens.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: SpendSenseFormat.categoryColor(tx.category)
                        .withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    SpendSenseFormat.categoryIcon(tx.category),
                    color: SpendSenseFormat.categoryColor(tx.category),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tx.merchant,
                        style: TextStyle(
                          color: tokens.textPrimary,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        '${tx.category.displayName} • ${SpendSenseFormat.shortDate(tx.timestamp)}',
                        style: TextStyle(
                          color: tokens.textSecondary,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              SpendSenseFormat.peso(
                isInflow ? tx.amount : -tx.amount,
                signed: true,
              ),
              style: TextStyle(
                color: isInflow ? tokens.inflow : tokens.textPrimary,
                fontSize: 30,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.8,
              ),
            ),
            const SizedBox(height: 14),
            _MetaRow(label: 'Wallet', value: walletName ?? 'Wallet #${tx.walletId}'),
            _MetaRow(label: 'Source', value: tx.source.wireValue),
            if (tx.senderId != null)
              _MetaRow(label: 'SMS Sender', value: tx.senderId!),
            if (tx.referenceId != null)
              _MetaRow(label: 'Reference ID', value: tx.referenceId!),
            _MetaRow(
              label: 'Confidence / Latency',
              value:
                  '${(tx.confidence * 100).toStringAsFixed(0)}% • ${tx.processingLatencyMs.toStringAsFixed(2)} ms',
            ),
            if (tx.note != null) _MetaRow(label: 'Note', value: tx.note!),

            if (_loadingSms || _decryptedSms != null) ...[
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: tokens.surfaceAlt,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: tokens.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.lock_rounded, size: 15, color: tokens.accent),
                        const SizedBox(width: 6),
                        Text(
                          'Decrypted Raw SMS (KeyStore AES-256-GCM)',
                          style: TextStyle(
                            color: tokens.accent,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (_loadingSms)
                      const LinearProgressIndicator()
                    else
                      SelectableText(
                        _decryptedSms ?? '',
                        style: TextStyle(
                          color: tokens.textPrimary,
                          fontSize: 12.5,
                          height: 1.4,
                        ),
                      ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () {
                      Navigator.of(context).pop();
                      if (!widget.parentContext.mounted) return;
                      showManualTransactionSheet(
                        context: widget.parentContext,
                        controller: widget.controller,
                        existing: tx,
                      );
                    },
                    icon: Icon(
                      tx.needsReview
                          ? Icons.verified_rounded
                          : Icons.edit_rounded,
                      size: 18,
                    ),
                    label: Text(tx.needsReview ? 'Fix & Verify' : 'Edit'),
                  ),
                ),
                const SizedBox(width: 10),
                OutlinedButton.icon(
                  onPressed: () async {
                    await widget.controller.deleteTransaction(tx.id);
                    if (context.mounted) Navigator.of(context).pop();
                  },
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    color: tokens.danger,
                    size: 18,
                  ),
                  label: Text(
                    'Delete',
                    style: TextStyle(color: tokens.danger),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final tokens = SpendSenseTokens.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(color: tokens.textSecondary, fontSize: 13),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(
                color: tokens.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
