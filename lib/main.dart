import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:spendsense/backend/spendsense_backend.dart';

void main() {
  runApp(const MyApp());
}

/// Temporary Backend Debug Harness for verifying SpendSense's native Kotlin core
/// on a physical Android device or AVD. Safe for the UI/UX team to replace once
/// frontend integration begins.
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SpendSense Backend Harness',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0F766E)),
        useMaterial3: true,
      ),
      home: const BackendDebugHomePage(),
    );
  }
}

class BackendDebugHomePage extends StatefulWidget {
  const BackendDebugHomePage({super.key});

  @override
  State<BackendDebugHomePage> createState() => _BackendDebugHomePageState();
}

class _BackendDebugHomePageState extends State<BackendDebugHomePage> {
  final _backend = SpendSensePlatformService.instance;
  StreamSubscription<SpendSenseEvent>? _eventSub;

  DashboardSummaryModel? _dashboard;
  BackendDiagnosticsModel? _diagnostics;
  PermissionStatusModel? _permissions;
  List<TransactionModel> _transactions = const [];
  List<SampleSmsTemplateModel> _templates = const [];
  final List<String> _eventLog = [];

  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _subscribeEvents();
    _refreshAll();
  }

  @override
  void dispose() {
    _eventSub?.cancel();
    super.dispose();
  }

  void _subscribeEvents() {
    _eventSub = _backend.events.listen(
      (event) {
        final summary = switch (event) {
          TransactionIngestedEvent(:final transaction, :final totalLatencyMs) =>
            'INGESTED ${transaction.type.wireValue} ₱${transaction.amount.toStringAsFixed(2)} '
                '• ${transaction.merchant} (${transaction.category.displayName}) '
                '[${totalLatencyMs.toStringAsFixed(1)} ms]',
          BudgetAlertEvent(:final budgetStatus) =>
            'BUDGET ${budgetStatus.severity.wireValue}: ${budgetStatus.budget.name} '
                '(${budgetStatus.utilizationPercent.toStringAsFixed(0)}%)',
          WalletUpdatedEvent(:final wallet) =>
            'WALLET ${wallet.name} → ₱${wallet.balance.toStringAsFixed(2)}',
          SmsIgnoredEvent(:final senderId, :final reason) =>
            'IGNORED ($senderId): $reason',
          TransactionUpdatedEvent(:final transaction) =>
            'UPDATED tx #${transaction.id}',
          TransactionDeletedEvent(:final transactionId) =>
            'DELETED tx #$transactionId',
          DataClearedEvent() => 'DATA CLEARED',
          InboxImportCompletedEvent(:final result) =>
            'INBOX IMPORT (${result.lookbackDays}d): +${result.importedCount} imported, '
                '${result.duplicateCount} dup, ${result.ignoredCount} ignored '
                '(${result.durationMs.toStringAsFixed(0)} ms)',
          UnknownBackendEvent(:final eventType) => 'EVENT $eventType',
        };
        if (!mounted) return;
        setState(() {
          _eventLog.insert(0, summary);
          if (_eventLog.length > 20) _eventLog.removeLast();
        });
        _refreshAll(silent: true);
      },
      onError: (Object err) {
        if (!mounted) return;
        setState(() => _error = 'EventChannel error: $err');
      },
    );
  }

  Future<void> _refreshAll({bool silent = false}) async {
    if (!silent && mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final results = await Future.wait([
        _backend.getDashboardSummary(period: BudgetPeriod.weekly),
        _backend.getDiagnostics(),
        _backend.checkPermissions(),
        _backend.getTransactions(limit: 25),
        _backend.getSampleSmsTemplates(),
      ]);
      if (!mounted) return;
      setState(() {
        _dashboard = results[0] as DashboardSummaryModel;
        _diagnostics = results[1] as BackendDiagnosticsModel;
        _permissions = results[2] as PermissionStatusModel;
        _transactions = results[3] as List<TransactionModel>;
        _templates = results[4] as List<SampleSmsTemplateModel>;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '$e';
        _loading = false;
      });
    }
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _simulateTemplate(SampleSmsTemplateModel tpl) async {
    try {
      final res = await _backend.simulateSms(
        sender: tpl.sender,
        body: tpl.body,
      );
      if (res.accepted) {
        final tx = res.transaction!;
        _showSnack(
          'Parsed ${tx.merchant} (₱${tx.amount.toStringAsFixed(2)}, '
          '${tx.category.displayName}) in ${res.totalLatencyMs.toStringAsFixed(1)} ms',
        );
      } else {
        _showSnack('Ignored: ${res.ignoredReason}');
      }
      await _refreshAll(silent: true);
    } catch (e) {
      _showSnack('Error: $e');
    }
  }

  Future<void> _addSampleManualCash() async {
    final wallets = _dashboard?.wallets ?? const [];
    if (wallets.isEmpty) return;
    final cashWallet = wallets.firstWhere(
      (w) => w.type == WalletType.cash,
      orElse: () => wallets.first,
    );
    final res = await _backend.addManualTransaction(
      walletId: cashWallet.id,
      amount: 75.0,
      type: TransactionType.outflow,
      category: ExpenseCategory.food,
      merchant: 'Campus Canteen',
      note: 'Manual cash test',
    );
    _showSnack(
      'Added manual ₱${res.transaction.amount.toStringAsFixed(2)} '
      '(${res.triggeredAlerts.length} budget alert(s))',
    );
    await _refreshAll(silent: true);
  }

  Future<void> _createSampleFoodBudget() async {
    final status = await _backend.upsertBudget(
      name: 'Weekly Food Budget',
      category: ExpenseCategory.food,
      limitAmount: 500.0,
      period: BudgetPeriod.weekly,
      warningThresholdPercent: 80.0,
      criticalThresholdPercent: 100.0,
    );
    _showSnack(
      'Budget saved: ${status.budget.name} '
      '(${status.utilizationPercent.toStringAsFixed(0)}% used)',
    );
    await _refreshAll(silent: true);
  }

  Future<void> _editWalletBalanceDialog(WalletModel wallet) async {
    final controller = TextEditingController(
      text: wallet.balance.toStringAsFixed(2),
    );
    final newBalance = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Set ${wallet.name} Balance'),
        content: TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'Opening / Current Balance (PHP)',
            prefixText: '₱ ',
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final parsed = double.tryParse(
                controller.text.trim().replaceAll(',', ''),
              );
              if (parsed != null) Navigator.of(ctx).pop(parsed);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (newBalance == null) return;
    try {
      final updated = await _backend.updateWalletBalance(
        walletId: wallet.id,
        newBalance: newBalance,
      );
      _showSnack(
        'Updated ${updated.name} balance to ₱${updated.balance.toStringAsFixed(2)}',
      );
      await _refreshAll(silent: true);
    } catch (e) {
      _showSnack('Failed to update balance: $e');
    }
  }

  Future<void> _importHistoricalSms() async {
    try {
      final result = await _backend.importInboxSms(lookbackDays: 30);
      _showSnack(
        'Imported ${result.importedCount} tx from ${result.scannedCount} SMS '
        '(${result.duplicateCount} duplicates, ${result.ignoredCount} ignored) '
        'in ${result.durationMs.toStringAsFixed(0)} ms',
      );
      await _refreshAll(silent: true);
    } catch (e) {
      _showSnack('Inbox import failed: $e');
    }
  }

  Future<void> _inspectDecryptedSms(TransactionModel tx) async {
    final raw = await _backend.decryptRawSms(tx.id);
    if (!mounted) return;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tx.merchant),
        content: SelectableText(
          'Category: ${tx.category.displayName}\n'
          'Source: ${tx.source.wireValue}\n'
          'Confidence: ${(tx.confidence * 100).toStringAsFixed(0)}%\n'
          'Latency: ${tx.processingLatencyMs.toStringAsFixed(2)} ms\n'
          'Ref: ${tx.referenceId ?? "N/A"}\n\n'
          'Decrypted Raw SMS (KeyStore AES-256-GCM):\n'
          '${raw ?? "(Manual entry — no raw SMS)"}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final diag = _diagnostics;
    final perms = _permissions;
    final dash = _dashboard;

    return Scaffold(
      appBar: AppBar(
        title: const Text('SpendSense Backend Harness'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: () => _refreshAll(),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _refreshAll,
              child: ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  if (_error != null)
                    Card(
                      color: Theme.of(context).colorScheme.errorContainer,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Text(_error!),
                      ),
                    ),

                  // 1. Diagnostics & Security Status
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Security & Performance Diagnostics',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 6),
                          if (diag != null) ...[
                            Text('Encrypted DB: ${diag.encryptionActive ? "YES" : "NO"} (${diag.encryptionCipher})'),
                            Text('KeyStore Hardware-Backed: ${diag.keyStoreHardwareBacked ? "YES" : "NO (Software/Emulator)"}'),
                            Text('Classifier: ${diag.classifierBackend}'),
                            Text(
                              'Latency: last ${diag.lastIngestionLatencyMs.toStringAsFixed(2)} ms | '
                              'avg ${diag.averageIngestionLatencyMs.toStringAsFixed(2)} ms '
                              '(${diag.ingestionSampleCount} samples)',
                            ),
                            Text('Total Rows: ${diag.totalTransactions} tx • ${diag.totalWallets} wallets • ${diag.activeBudgets} budgets'),
                          ],
                        ],
                      ),
                    ),
                  ),

                  // 2. Permissions
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Android Permissions (API ${perms?.androidSdkInt ?? "?"})',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              FilledButton.tonalIcon(
                                icon: Icon(
                                  perms?.allSmsPermissionsGranted == true
                                      ? Icons.check_circle
                                      : Icons.sms,
                                ),
                                label: Text(
                                  perms?.allSmsPermissionsGranted == true
                                      ? 'SMS Granted'
                                      : 'Request SMS Permission',
                                ),
                                onPressed: () async {
                                  await _backend.requestSmsPermissions();
                                  await _refreshAll(silent: true);
                                },
                              ),
                              FilledButton.tonalIcon(
                                icon: Icon(
                                  perms?.notificationsGranted == true
                                      ? Icons.check_circle
                                      : Icons.notifications,
                                ),
                                label: Text(
                                  perms?.notificationsGranted == true
                                      ? 'Notifications Granted'
                                      : 'Request Notifications',
                                ),
                                onPressed: () async {
                                  await _backend.requestNotificationPermission();
                                  await _refreshAll(silent: true);
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  // 3. Wallets & Weekly Summary
                  if (dash != null)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Total Balance: ₱${dash.totalBalance.toStringAsFixed(2)}',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            Text(
                              'Weekly Inflow: +₱${dash.periodInflow.toStringAsFixed(2)}  |  '
                              'Outflow: -₱${dash.periodOutflow.toStringAsFixed(2)}',
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Tap a wallet to set its opening balance:',
                              style: TextStyle(fontSize: 12),
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: dash.wallets
                                  .map(
                                    (w) => ActionChip(
                                      avatar: const Icon(Icons.edit, size: 16),
                                      label: Text(
                                        '${w.name}: ₱${w.balance.toStringAsFixed(2)}',
                                      ),
                                      onPressed: () => _editWalletBalanceDialog(w),
                                    ),
                                  )
                                  .toList(),
                            ),
                            if (dash.budgetStatuses.isNotEmpty) ...[
                              const Divider(),
                              ...dash.budgetStatuses.map(
                                (b) => Text(
                                  'Budget "${b.budget.name}": '
                                  '₱${b.spentAmount.toStringAsFixed(2)} / '
                                  '₱${b.budget.limitAmount.toStringAsFixed(2)} '
                                  '(${b.utilizationPercent.toStringAsFixed(0)}% • ${b.severity.wireValue})',
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),

                  // 4. Quick Backend Actions
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Quick Backend Actions',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              ElevatedButton(
                                onPressed: _addSampleManualCash,
                                child: const Text('+ Manual ₱75 Food'),
                              ),
                              ElevatedButton(
                                onPressed: _createSampleFoodBudget,
                                child: const Text('Set ₱500 Food Budget'),
                              ),
                              FilledButton.tonalIcon(
                                icon: const Icon(Icons.download),
                                onPressed: _importHistoricalSms,
                                label: const Text('Import Inbox SMS (30d)'),
                              ),
                              OutlinedButton(
                                onPressed: () async {
                                  final n = await _backend.seedBenchmarkData(count: 500);
                                  _showSnack('Seeded $n benchmark rows');
                                  await _refreshAll(silent: true);
                                },
                                child: const Text('Seed 500 Rows'),
                              ),
                              OutlinedButton(
                                onPressed: () async {
                                  await _backend.clearAllData();
                                  _showSnack('Cleared DB & reseeded default wallets');
                                  await _refreshAll(silent: true);
                                },
                                child: const Text('Clear Data'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  // 5. Built-in SMS Simulator Drawer Controls
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'SMS Simulator (Tap to Inject Through Kotlin Pipeline)',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: _templates
                                .map(
                                  (tpl) => ActionChip(
                                    label: Text(tpl.label),
                                    onPressed: () => _simulateTemplate(tpl),
                                  ),
                                )
                                .toList(),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // 6. Live EventChannel Log
                  if (_eventLog.isNotEmpty)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Live EventChannel Stream',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 6),
                            ..._eventLog.take(6).map(
                              (line) => Text(
                                '• $line',
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                  // 7. Recent Transactions
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Recent Transactions (${_transactions.length}) — Tap to Decrypt SMS',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 6),
                          if (_transactions.isEmpty)
                            const Text('No transactions yet. Tap an SMS Simulator chip above.')
                          else
                            ..._transactions.map(
                              (tx) => ListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                title: Text(tx.merchant),
                                subtitle: Text(
                                  '${tx.category.displayName} • ${tx.source.wireValue}'
                                  '${tx.needsReview ? " • NEEDS REVIEW" : ""}',
                                ),
                                trailing: Text(
                                  '${tx.type == TransactionType.inflow ? "+" : "-"}₱${tx.amount.toStringAsFixed(2)}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: tx.type == TransactionType.inflow
                                        ? Colors.green.shade700
                                        : Colors.red.shade700,
                                  ),
                                ),
                                onTap: () => _inspectDecryptedSms(tx),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
