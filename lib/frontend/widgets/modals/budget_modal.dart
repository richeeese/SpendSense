import 'package:material_ui/material_ui.dart';
import 'package:spendsense/backend/spendsense_backend.dart';

import '../../controllers/spendsense_controller.dart';
import '../../theme/app_theme.dart';

Future<void> showBudgetModal({
  required BuildContext context,
  required SpendSenseController controller,
  BudgetModel? existing,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _BudgetFormSheet(
      controller: controller,
      existing: existing,
    ),
  );
}

class _BudgetFormSheet extends StatefulWidget {
  const _BudgetFormSheet({
    required this.controller,
    this.existing,
  });

  final SpendSenseController controller;
  final BudgetModel? existing;

  @override
  State<_BudgetFormSheet> createState() => _BudgetFormSheetState();
}

class _BudgetFormSheetState extends State<_BudgetFormSheet> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _limitCtrl;
  ExpenseCategory? _category;
  late BudgetPeriod _period;
  late double _warningPct;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final b = widget.existing;
    _nameCtrl = TextEditingController(text: b?.name ?? '');
    _limitCtrl = TextEditingController(
      text: b != null ? b.limitAmount.toStringAsFixed(0) : '1000',
    );
    _category = b?.category;
    _period = b?.period ?? BudgetPeriod.weekly;
    _warningPct = b?.warningThresholdPercent ?? 80.0;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _limitCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final limit = double.tryParse(_limitCtrl.text.trim().replaceAll(',', ''));
    if (limit == null || limit <= 0) return;

    final name = _nameCtrl.text.trim().isEmpty
        ? (_category == null
            ? '${_period.wireValue} Allowance'
            : '${_category!.displayName} Budget')
        : _nameCtrl.text.trim();

    setState(() => _saving = true);
    try {
      await widget.controller.upsertBudget(
        id: widget.existing?.id,
        name: name,
        category: _category,
        limitAmount: limit,
        period: _period,
        warningThresholdPercent: _warningPct,
      );
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = SpendSenseTokens.of(context);
    final inset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(color: tokens.border),
      ),
      padding: EdgeInsets.fromLTRB(20, 14, 20, 24 + inset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    widget.existing == null
                        ? 'New Budget Envelope'
                        : 'Edit Budget Envelope',
                    style: TextStyle(
                      color: tokens.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (widget.existing != null)
                  IconButton(
                    icon: Icon(Icons.delete_outline_rounded, color: tokens.danger),
                    onPressed: () async {
                      await widget.controller.deleteBudget(widget.existing!.id);
                      if (context.mounted) Navigator.of(context).pop();
                    },
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Budget Name',
                hintText: 'e.g. Weekly Food Allowance',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _limitCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Spending Limit (PHP)',
                prefixText: '₱ ',
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Period',
              style: TextStyle(
                color: tokens.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              children: [
                for (final p in const [
                  BudgetPeriod.daily,
                  BudgetPeriod.weekly,
                  BudgetPeriod.monthly,
                ])
                  ChoiceChip(
                    label: Text(p.wireValue),
                    selected: _period == p,
                    onSelected: (_) => setState(() => _period = p),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Category Scope',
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
                ChoiceChip(
                  label: const Text('All Categories (Overall)'),
                  selected: _category == null,
                  onSelected: (_) => setState(() => _category = null),
                ),
                for (final cat in ExpenseCategory.values.where(
                  (c) => c != ExpenseCategory.allowanceIncome,
                ))
                  ChoiceChip(
                    label: Text(cat.displayName),
                    selected: _category == cat,
                    onSelected: (_) => setState(() => _category = cat),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Text(
                  'Warning alert at ${_warningPct.toStringAsFixed(0)}%',
                  style: TextStyle(
                    color: tokens.textSecondary,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            Slider(
              value: _warningPct,
              min: 50,
              max: 95,
              divisions: 9,
              onChanged: (v) => setState(() => _warningPct = v),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton(
                onPressed: _saving ? null : _save,
                child: Text(_saving ? 'Saving...' : 'Save Budget'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
