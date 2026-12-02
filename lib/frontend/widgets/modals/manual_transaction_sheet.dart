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
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _ManualTransactionForm(
      controller: controller,
      existing: existing,
      initialType: existing?.type ?? initialType,
    ),
  );
}

class _ManualTransactionForm extends StatefulWidget {
  const _ManualTransactionForm({
    required this.controller,
    required this.initialType,
    this.existing,
  });

  final SpendSenseController controller;
  final TransactionModel? existing;
  final TransactionType initialType;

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
    _walletId = tx?.walletId ?? (wallets.isNotEmpty ? wallets.first.id : null);
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _merchantCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final amount = double.tryParse(
      _amountCtrl.text.trim().replaceAll(',', ''),
    );
    if (amount == null || amount <= 0 || _walletId == null) return;

    setState(() => _saving = true);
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
      padding: EdgeInsets.fromLTRB(20, 12, 20, 24 + bottomInset),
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
            const SizedBox(height: 14),
            Text(
              widget.existing == null
                  ? 'Log Transaction'
                  : widget.existing!.needsReview
                      ? 'Review & Correct Transaction'
                      : 'Edit Transaction',
              style: TextStyle(
                color: tokens.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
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
              style: TextStyle(
                color: tokens.textPrimary,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
              decoration: const InputDecoration(
                labelText: 'Amount (PHP)',
                prefixText: '₱ ',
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
                    label: Text(w.name),
                    selected: _walletId == w.id,
                    onSelected: (_) => setState(() => _walletId = w.id),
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
