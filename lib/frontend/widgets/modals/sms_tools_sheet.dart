import 'package:material_ui/material_ui.dart';

import '../../controllers/spendsense_controller.dart';
import '../../theme/app_theme.dart';

/// Built-in Simulated SMS Testing Drawer + Historical 30-Day Inbox Import + Runtime Permissions.
Future<void> showSmsToolsSheet({
  required BuildContext context,
  required SpendSenseController controller,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _SmsToolsSheetContent(controller: controller),
  );
}

class _SmsToolsSheetContent extends StatefulWidget {
  const _SmsToolsSheetContent({required this.controller});
  final SpendSenseController controller;

  @override
  State<_SmsToolsSheetContent> createState() => _SmsToolsSheetContentState();
}

class _SmsToolsSheetContentState extends State<_SmsToolsSheetContent> {
  final _senderCtrl = TextEditingController(text: 'GCash');
  final _bodyCtrl = TextEditingController();
  bool _importing = false;
  String? _statusMessage;

  @override
  void dispose() {
    _senderCtrl.dispose();
    _bodyCtrl.dispose();
    super.dispose();
  }

  Future<void> _injectCustom() async {
    final sender = _senderCtrl.text.trim();
    final body = _bodyCtrl.text.trim();
    if (sender.isEmpty || body.isEmpty) return;
    final res = await widget.controller.simulateSms(sender: sender, body: body);
    if (!mounted) return;
    setState(() {
      _statusMessage = res.accepted
          ? 'Accepted: ${res.transaction?.merchant} (₱${res.transaction?.amount.toStringAsFixed(2)}) in ${res.totalLatencyMs.toStringAsFixed(1)} ms'
          : 'Ignored: ${res.ignoredReason}';
    });
  }

  Future<void> _runInboxImport() async {
    setState(() {
      _importing = true;
      _statusMessage = null;
    });
    try {
      final res = await widget.controller.importInboxSms(lookbackDays: 30);
      if (!mounted) return;
      setState(() {
        _statusMessage =
            'Scanned ${res.scannedCount} SMS → Imported ${res.importedCount}, '
            '${res.duplicateCount} duplicates, ${res.ignoredCount} ignored '
            '(${res.durationMs.toStringAsFixed(0)} ms)';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _statusMessage = 'Import error: $e');
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = SpendSenseTokens.of(context);
    final inset = MediaQuery.of(context).viewInsets.bottom;

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final perms = widget.controller.permissions;
        final templates = widget.controller.sampleTemplates;

        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.78,
          minChildSize: 0.56,
          maxChildSize: 0.92,
          snap: true,
          snapSizes: const [0.78, 0.92],
          builder: (context, scrollController) {
            return Container(
              decoration: BoxDecoration(
                color: tokens.surface,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(28),
                ),
                border: Border.all(color: tokens.border),
              ),
              child: ListView(
                controller: scrollController,
                physics: const ClampingScrollPhysics(),
                padding: EdgeInsets.fromLTRB(20, 14, 20, 28 + inset),
                children: [
                  Center(
                    child: Container(
                      width: 44,
                      height: 4.5,
                      decoration: BoxDecoration(
                        color: tokens.border,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'SMS Ingestion & Testing Drawer',
                    style: TextStyle(
                      color: tokens.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    'Offline GSM permissions, 30-day inbox import & SIM-free SMS simulator',
                    style: TextStyle(
                      color: tokens.textSecondary,
                      fontSize: 12.5,
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Permissions & Inbox Import Row
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.tonalIcon(
                        onPressed: () =>
                            widget.controller.requestSmsPermissions(),
                        icon: Icon(
                          perms?.allSmsPermissionsGranted == true
                              ? Icons.check_circle_rounded
                              : Icons.sms_rounded,
                          size: 18,
                        ),
                        label: Text(
                          perms?.allSmsPermissionsGranted == true
                              ? 'SMS Granted'
                              : 'Grant SMS',
                        ),
                      ),
                      FilledButton.tonalIcon(
                        onPressed: () =>
                            widget.controller.requestNotificationPermission(),
                        icon: Icon(
                          perms?.notificationsGranted == true
                              ? Icons.check_circle_rounded
                              : Icons.notifications_active_rounded,
                          size: 18,
                        ),
                        label: Text(
                          perms?.notificationsGranted == true
                              ? 'Alerts Granted'
                              : 'Grant Alerts',
                        ),
                      ),
                      FilledButton.icon(
                        onPressed: _importing ? null : _runInboxImport,
                        icon: const Icon(Icons.download_rounded, size: 18),
                        label: Text(
                          _importing
                              ? 'Scanning...'
                              : 'Import Inbox SMS (30d)',
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: widget.controller.busy
                            ? null
                            : () async {
                                final removed =
                                    await widget.controller.clearFakeData();
                                if (!mounted) return;
                                setState(() {
                                  _statusMessage = removed == 0
                                      ? 'No simulated/demo entries found. Real scanned SMS kept.'
                                      : 'Cleared $removed simulated/demo entries (real scanned SMS preserved).';
                                });
                              },
                        icon: const Icon(
                          Icons.cleaning_services_rounded,
                          size: 18,
                        ),
                        label: const Text('Clear Fake Inputs'),
                      ),
                    ],
                  ),

                  if (_statusMessage != null) ...[
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: tokens.accent.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        _statusMessage!,
                        style: TextStyle(
                          color: tokens.textPrimary,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],

                  const SizedBox(height: 16),
                  Text(
                    'Curated Sample Receipts (Tap to Inject)',
                    style: TextStyle(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final tpl in templates)
                        ActionChip(
                          label: Text(tpl.label, style: const TextStyle(fontSize: 12)),
                          onPressed: () async {
                            final res = await widget.controller.simulateSms(
                              sender: tpl.sender,
                              body: tpl.body,
                            );
                            if (!mounted) return;
                            setState(() {
                              _statusMessage = res.accepted
                                  ? 'Ingested ${res.transaction?.merchant} in ${res.totalLatencyMs.toStringAsFixed(1)} ms'
                                  : 'Ignored (${tpl.sender}): ${res.ignoredReason}';
                            });
                          },
                        ),
                    ],
                  ),

                  const SizedBox(height: 16),
                  Text(
                    'Custom SMS Payload',
                    style: TextStyle(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _senderCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Sender ID (e.g. GCash, Maya, GoTyme, BDO)',
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _bodyCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Paste SMS Receipt Text',
                      hintText:
                          'You have paid PHP 150.00 to JOLLIBEE via GCash. Ref. No. 1234567890.',
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _injectCustom,
                      child: const Text('Inject Custom SMS'),
                    ),
                  ),

                  if (widget.controller.liveFeed.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text(
                      'Live EventChannel Log',
                      style: TextStyle(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    for (final item in widget.controller.liveFeed.take(6))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: Text(
                          '• $item',
                          style: TextStyle(
                            color: tokens.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }
}

/// Security, Encryption & Evaluation Profiling Sheet (SQLCipher, KeyStore, 500-row benchmark).
Future<void> showDiagnosticsSheet({
  required BuildContext context,
  required SpendSenseController controller,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final tokens = SpendSenseTokens.of(context);
        final diag = controller.diagnostics;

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
                const SizedBox(height: 14),
                Row(
                  children: [
                    Icon(Icons.verified_user_rounded, color: tokens.accent),
                    const SizedBox(width: 8),
                    Text(
                      'Security & Performance Diagnostics',
                      style: TextStyle(
                        color: tokens.textPrimary,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                if (diag != null) ...[
                  _DiagTile(
                    icon: Icons.lock_rounded,
                    title: 'Encrypted Storage',
                    value: diag.encryptionActive
                        ? diag.encryptionCipher
                        : 'Disabled',
                  ),
                  _DiagTile(
                    icon: Icons.memory_rounded,
                    title: 'Android KeyStore Hardware',
                    value: diag.keyStoreHardwareBacked
                        ? 'TEE / StrongBox Hardware-Backed'
                        : 'Software / Emulator KeyStore',
                  ),
                  _DiagTile(
                    icon: Icons.wifi_off_rounded,
                    title: 'Zero Network Boundary',
                    value: diag.zeroNetworkPermissionEnforced
                        ? 'Enforced (0 KB outbound)'
                        : 'Debug build (INTERNET for hot-reload only)',
                  ),
                  _DiagTile(
                    icon: Icons.psychology_rounded,
                    title: 'Expense Classifier',
                    value: diag.classifierBackend,
                  ),
                  _DiagTile(
                    icon: Icons.speed_rounded,
                    title: 'Ingestion Latency (Target < 250 ms)',
                    value:
                        'Last: ${diag.lastIngestionLatencyMs.toStringAsFixed(2)} ms • '
                        'Avg: ${diag.averageIngestionLatencyMs.toStringAsFixed(2)} ms '
                        '(${diag.ingestionSampleCount} runs)',
                  ),
                  _DiagTile(
                    icon: Icons.storage_rounded,
                    title: 'Encrypted Ledger Rows',
                    value:
                        '${diag.totalTransactions} tx • ${diag.totalWallets} wallets • ${diag.activeBudgets} active budgets',
                  ),
                ],
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.tonalIcon(
                      onPressed: controller.busy
                          ? null
                          : () => controller.seedBenchmarkData(count: 500),
                      icon: const Icon(Icons.dataset_rounded, size: 18),
                      label: const Text('Seed 500 Benchmark Rows'),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: controller.busy
                          ? null
                          : () => controller.clearFakeData(),
                      icon: const Icon(
                        Icons.cleaning_services_rounded,
                        size: 18,
                      ),
                      label: const Text('Clear Fake Data Only'),
                    ),
                    OutlinedButton.icon(
                      onPressed: controller.busy
                          ? null
                          : () => controller.clearAllData(),
                      icon: Icon(
                        Icons.delete_sweep_rounded,
                        size: 18,
                        color: tokens.danger,
                      ),
                      label: Text(
                        'Clear All Data',
                        style: TextStyle(color: tokens.danger),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

class _DiagTile extends StatelessWidget {
  const _DiagTile({
    required this.icon,
    required this.title,
    required this.value,
  });

  final IconData icon;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    final tokens = SpendSenseTokens.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: tokens.accent),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: tokens.textSecondary,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  value,
                  style: TextStyle(
                    color: tokens.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
