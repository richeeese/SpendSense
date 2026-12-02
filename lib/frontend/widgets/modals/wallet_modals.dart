import 'package:material_ui/material_ui.dart';
import 'package:spendsense/backend/spendsense_backend.dart';

import '../../controllers/spendsense_controller.dart';
import '../../theme/app_theme.dart';

Future<void> showSetWalletBalanceDialog({
  required BuildContext context,
  required SpendSenseController controller,
  required WalletModel wallet,
}) async {
  final value = await showDialog<double>(
    context: context,
    builder: (ctx) => _SetWalletBalanceDialog(wallet: wallet),
  );
  if (value != null) {
    await controller.updateWalletBalance(wallet.id, value);
  }
}

class _SetWalletBalanceDialog extends StatefulWidget {
  const _SetWalletBalanceDialog({required this.wallet});
  final WalletModel wallet;

  @override
  State<_SetWalletBalanceDialog> createState() =>
      _SetWalletBalanceDialogState();
}

class _SetWalletBalanceDialogState extends State<_SetWalletBalanceDialog> {
  late final TextEditingController _textCtrl;

  @override
  void initState() {
    super.initState();
    _textCtrl = TextEditingController(
      text: widget.wallet.balance.toStringAsFixed(2),
    );
  }

  @override
  void dispose() {
    _textCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Set ${widget.wallet.name} Balance'),
      content: TextField(
        controller: _textCtrl,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        autofocus: true,
        decoration: const InputDecoration(
          labelText: 'Opening / Current Balance (PHP)',
          prefixText: '₱ ',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            final parsed = double.tryParse(
              _textCtrl.text.trim().replaceAll(',', ''),
            );
            if (parsed != null) Navigator.of(context).pop(parsed);
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}

Future<void> showCreateWalletSheet({
  required BuildContext context,
  required SpendSenseController controller,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _CreateWalletSheet(controller: controller),
  );
}

class _CreateWalletSheet extends StatefulWidget {
  const _CreateWalletSheet({required this.controller});
  final SpendSenseController controller;

  @override
  State<_CreateWalletSheet> createState() => _CreateWalletSheetState();
}

class _CreateWalletSheetState extends State<_CreateWalletSheet> {
  final _nameCtrl = TextEditingController();
  final _balanceCtrl = TextEditingController(text: '0.00');
  final _tagCtrl = TextEditingController();
  WalletType _type = WalletType.bank;
  bool _saving = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _balanceCtrl.dispose();
    _tagCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) return;
    final bal = double.tryParse(_balanceCtrl.text.trim().replaceAll(',', '')) ?? 0.0;
    final tag = _tagCtrl.text.trim().isEmpty ? null : _tagCtrl.text.trim();

    setState(() => _saving = true);
    try {
      await widget.controller.createWallet(
        name: name,
        type: _type,
        initialBalance: bal,
        providerTag: tag,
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
            Text(
              'Add Custom Wallet',
              style: TextStyle(
                color: tokens.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Wallet Name',
                hintText: 'e.g. GoTyme, SeaBank, Dorm Allowance',
              ),
              autofocus: true,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                for (final t in WalletType.values)
                  ChoiceChip(
                    label: Text(t.wireValue),
                    selected: _type == t,
                    onSelected: (_) => setState(() => _type = t),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _balanceCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Opening Balance (PHP)',
                prefixText: '₱ ',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _tagCtrl,
              decoration: const InputDecoration(
                labelText: 'SMS Auto-Route Tag (Optional)',
                hintText: 'e.g. GOTYME, SEABANK, BDO, BPI',
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton(
                onPressed: _saving ? null : _save,
                child: Text(_saving ? 'Creating...' : 'Create Wallet'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
