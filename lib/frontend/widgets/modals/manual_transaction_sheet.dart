import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendsense/backend/spendsense_backend.dart';

import '../../controllers/spendsense_controller.dart';
import '../../theme/app_theme.dart';
import '../formatters.dart';

/// Modal bottom sheet for logging a new manual transaction OR editing/reviewing an existing one.
Future<void> showManualTransactionSheet({
  required BuildContext context,
  required SpendSenseController controller,
  TransactionModel? existing,
  TransactionType initialType = TransactionType.outflow,
  int? initialWalletId,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _ManualTransactionForm(
      parentContext: context,
      controller: controller,
      existing: existing,
      initialType: existing?.type ?? initialType,
      initialWalletId: initialWalletId,
    ),
  );
}

class _ManualTransactionForm extends StatefulWidget {
  const _ManualTransactionForm({
    required this.parentContext,
    required this.controller,
    required this.initialType,
    this.existing,
    this.initialWalletId,
  });

  final BuildContext parentContext;
  final SpendSenseController controller;
  final TransactionModel? existing;
  final TransactionType initialType;
  final int? initialWalletId;

  @override
  State<_ManualTransactionForm> createState() => _ManualTransactionFormState();
}

class _ManualTransactionFormState extends State<_ManualTransactionForm> {
  late final TextEditingController _amountCtrl;
  late final TextEditingController _merchantCtrl;
  late final TextEditingController _noteCtrl;

  late TransactionType _type;
  late ExpenseCategory _category;
  int? _walletId;
  bool _saving = false;
  String? _amountError;

  @override
  void initState() {
    super.initState();
    final tx = widget.existing;
    _type = widget.initialType;
    _category = tx?.category ??
        (_type == TransactionType.inflow
            ? ExpenseCategory.allowanceIncome
            : ExpenseCategory.food);
    _amountCtrl = TextEditingController(
      text: tx != null ? tx.amount.toStringAsFixed(2) : '',
    );
    _merchantCtrl = TextEditingController(text: tx?.merchant ?? '');
    _noteCtrl = TextEditingController(text: tx?.note ?? '');

    final wallets = widget.controller.wallets;
    if (tx != null) {
      _walletId = tx.walletId;
    } else if (widget.initialWalletId != null &&
        wallets.any((w) => w.id == widget.initialWalletId)) {
      _walletId = widget.initialWalletId;
    } else if (wallets.isNotEmpty) {
      if (_type == TransactionType.outflow) {
        final funded = wallets.where((w) => w.balance > 0).toList();
        _walletId = funded.isNotEmpty ? funded.first.id : wallets.first.id;
      } else {
        _walletId = wallets.first.id;
      }
    }
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _merchantCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  double _effectiveAvailableBalance(WalletModel wallet) {
    final existing = widget.existing;
    if (existing != null && existing.walletId == wallet.id) {
      final oldDelta = existing.type == TransactionType.inflow
          ? existing.amount
          : -existing.amount;
      return wallet.balance - oldDelta;
    }
    return wallet.balance;
  }

  Future<void> _showInsufficientBalanceDialog(String message) async {
    final tokens = SpendSenseTokens.of(context);
    final action = await showDialog<String>(
      context: context,
      barrierDismissible: true,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: tokens.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: tokens.border),
        ),
        title: Row(
          children: [
            Icon(
              Icons.account_balance_wallet_outlined,
              color: tokens.danger,
              size: 22,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Insufficient Balance',
                style: TextStyle(
                  color: tokens.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          message,
          style: TextStyle(
            color: tokens.textSecondary,
            fontSize: 14,
            height: 1.4,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop('cancel'),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogCtx).pop('allowance'),
            child: const Text('Log Allowance'),
          ),
        ],
      ),
    );

    if (!mounted) return;

    if (action == 'cancel') {
      // Return the user directly to the previous tab before opening Log Transaction
      Navigator.of(context).pop();
    } else if (action == 'allowance') {
      if (widget.existing != null) {
        final targetWalletId = _walletId;
        final parentCtx = widget.parentContext;
        Navigator.of(context).pop();
        if (parentCtx.mounted) {
          showManualTransactionSheet(
            context: parentCtx,
            controller: widget.controller,
            initialType: TransactionType.inflow,
            initialWalletId: targetWalletId,
          );
        }
      } else {
        setState(() {
          _type = TransactionType.inflow;
          _category = ExpenseCategory.allowanceIncome;
          _amountCtrl.clear();
          _merchantCtrl.clear();
          _noteCtrl.clear();
          _amountError = null;
        });
      }
    }
  }

  Future<void> _submit() async {
    final amount = double.tryParse(
      _amountCtrl.text.trim().replaceAll(',', ''),
    );
    if (amount == null || !amount.isFinite || amount <= 0) {
      setState(() {
        _amountError = 'Enter a valid amount greater than ₱0.00.';
      });
      return;
    }
    if (_walletId == null) {
      setState(() {
        _amountError = 'Please select a wallet first.';
      });
      return;
    }

    final shouldCheckBalance = _type == TransactionType.outflow &&
        (widget.existing == null ||
            widget.existing!.source == TransactionSource.manual);

    if (shouldCheckBalance) {
      final selectedWallet = widget.controller.wallets
          .where((w) => w.id == _walletId)
          .firstOrNull;
      if (selectedWallet != null) {
        final available = _effectiveAvailableBalance(selectedWallet);
        if (amount > available + 0.0001) {
          final message = available <= 0.0001
              ? '${selectedWallet.name} currently has no available balance (${SpendSenseFormat.peso(available)}). Log an allowance first or choose another wallet.'
              : 'Insufficient balance in ${selectedWallet.name} (available ${SpendSenseFormat.peso(available)}, entered ${SpendSenseFormat.peso(amount)}).';
          await _showInsufficientBalanceDialog(message);
          return;
        }
      }
    }

    setState(() {
      _saving = true;
      _amountError = null;
    });
    try {
      final merchant = _merchantCtrl.text.trim().isEmpty
          ? (_type == TransactionType.inflow ? 'Cash Inflow' : 'Manual Expense')
          : _merchantCtrl.text.trim();
      final note = _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim();

      if (widget.existing != null) {
        await widget.controller.updateTransaction(
          transactionId: widget.existing!.id,
          walletId: _walletId,
          amount: amount,
          type: _type,
          category: _category,
          merchant: merchant,
          note: note,
          needsReview: false,
        );
      } else {
        await widget.controller.addManualTransaction(
          walletId: _walletId!,
          amount: amount,
          type: _type,
          category: _category,
          merchant: merchant,
          note: note,
        );
      }
      if (mounted) Navigator.of(context).pop();
    } on PlatformException catch (e) {
      if (mounted) {
        final msg = e.message ?? 'Unable to save transaction. Please try again.';
        if (msg.toLowerCase().contains('balance')) {
          await _showInsufficientBalanceDialog(msg);
        } else {
          setState(() => _amountError = msg);
        }
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = SpendSenseTokens.of(context);
    final wallets = widget.controller.wallets;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(color: tokens.border),
      ),
      padding: EdgeInsets.fromLTRB(20, 22, 20, 24 + bottomInset),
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
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: Text(
                    widget.existing == null
                        ? 'Log Transaction'
                        : widget.existing!.needsReview
                            ? 'Review & Correct Transaction'
                            : 'Edit Transaction',
                    style: TextStyle(
                      color: tokens.textPrimary,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(
                    Icons.close_rounded,
                    color: tokens.textSecondary,
                    size: 24,
                  ),
                  tooltip: 'Close',
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Outflow / Inflow Segmented Toggle
            Row(
              children: [
                Expanded(
                  child: ChoiceChip(
                    label: const Center(child: Text('Expense (Outflow)')),
                    selected: _type == TransactionType.outflow,
                    onSelected: (_) => setState(() {
                      _type = TransactionType.outflow;
                      _amountError = null;
                      if (_category == ExpenseCategory.allowanceIncome) {
                        _category = ExpenseCategory.food;
                      }
                    }),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ChoiceChip(
                    label: const Center(child: Text('Allowance (Inflow)')),
                    selected: _type == TransactionType.inflow,
                    onSelected: (_) => setState(() {
                      _type = TransactionType.inflow;
                      _amountError = null;
                      _category = ExpenseCategory.allowanceIncome;
                    }),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            TextField(
              controller: _amountCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              onChanged: (_) {
                if (_amountError != null) {
                  setState(() => _amountError = null);
                }
              },
              style: TextStyle(
                color: tokens.textPrimary,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
              decoration: InputDecoration(
                labelText: 'Amount (PHP)',
                prefixText: '₱ ',
                errorText: _amountError,
              ),
              autofocus: widget.existing == null,
            ),
            const SizedBox(height: 12),

            TextField(
              controller: _merchantCtrl,
              decoration: const InputDecoration(
                labelText: 'Merchant / Source',
                hintText: 'e.g. Campus Canteen, Jollibee, Weekly Allowance',
              ),
            ),
            const SizedBox(height: 12),

            // Wallet selector
            Text(
              'Wallet',
              style: TextStyle(
                color: tokens.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final w in wallets)
                  ChoiceChip(
                    label: Text(
                      '${w.name} · ${SpendSenseFormat.peso(w.balance, hidden: widget.controller.balanceHidden)}',
                    ),
                    selected: _walletId == w.id,
                    onSelected: (_) => setState(() {
                      _walletId = w.id;
                      _amountError = null;
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 12),

            // Category selector
            Text(
              'Category',
              style: TextStyle(
                color: tokens.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final cat in ExpenseCategory.values)
                  ChoiceChip(
                    avatar: Icon(
                      SpendSenseFormat.categoryIcon(cat),
                      size: 15,
                    ),
                    label: Text(cat.displayName),
                    selected: _category == cat,
                    onSelected: (_) => setState(() => _category = cat),
                  ),
              ],
            ),
            const SizedBox(height: 12),

            TextField(
              controller: _noteCtrl,
              decoration: const InputDecoration(
                labelText: 'Note (Optional)',
                hintText: 'e.g. Lunch with lab group',
              ),
            ),
            const SizedBox(height: 18),

            SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton(
                onPressed: _saving ? null : _submit,
                child: Text(
                  _saving
                      ? 'Saving...'
                      : widget.existing == null
                          ? 'Save Transaction'
                          : 'Confirm & Update',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
