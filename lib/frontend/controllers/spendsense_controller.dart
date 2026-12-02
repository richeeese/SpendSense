import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:spendsense/backend/spendsense_backend.dart';

import '../theme/app_style.dart';

/// Central UI state controller for SpendSense's frontend.
///
/// Wraps [SpendSensePlatformService.instance], listens to real-time Kotlin [EventChannel]
/// updates, and coordinates active visual preview style, Light/Dark mode, and period filters.
class SpendSenseController extends ChangeNotifier {
  SpendSenseController() {
    _subscribeEvents();
    refreshAll();
  }

  final SpendSensePlatformService _backend = SpendSensePlatformService.instance;
  StreamSubscription<SpendSenseEvent>? _eventSub;

  // Visual Preview & UI Preferences
  SpendSenseStyle _style = SpendSenseStyle.emeraldGlass;
  ThemeMode _themeMode = ThemeMode.light;
  int _selectedTab = 0;
  int _tabVisitCount = 0;
  BudgetPeriod _selectedPeriod = BudgetPeriod.weekly;
  bool _userPickedPeriod = false;
  bool _balanceHidden = false;

  // Live Backend State
  DashboardSummaryModel? _dashboard;
  List<TransactionModel> _transactions = const [];
  List<SampleSmsTemplateModel> _sampleTemplates = const [];
  BackendDiagnosticsModel? _diagnostics;
  PermissionStatusModel? _permissions;

  // Status & Real-Time Feed
  bool _loading = true;
  bool _busy = false;
  bool _suppressEventRefresh = false;
  String? _error;
  final List<String> _liveFeed = [];

  // Optional transient notification banner message
  String? _latestToast;
  int _toastSequence = 0;

  SpendSenseStyle get style => _style;
  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _themeMode == ThemeMode.dark;
  int get selectedTab => _selectedTab;
  int get tabVisitCount => _tabVisitCount;
  BudgetPeriod get selectedPeriod => _selectedPeriod;
  bool get balanceHidden => _balanceHidden;

  DashboardSummaryModel? get dashboard => _dashboard;
  List<WalletModel> get wallets => _dashboard?.wallets ?? const [];
  List<BudgetStatusModel> get budgetStatuses =>
      _dashboard?.budgetStatuses ?? const [];
  List<CategoryTotalModel> get categoryBreakdown =>
      _dashboard?.categoryBreakdown ?? const [];
  List<TransactionModel> get transactions => _transactions;
  List<SampleSmsTemplateModel> get sampleTemplates => _sampleTemplates;
  BackendDiagnosticsModel? get diagnostics => _diagnostics;
  PermissionStatusModel? get permissions => _permissions;

  bool get loading => _loading;
  bool get busy => _busy;
  String? get error => _error;
  List<String> get liveFeed => List.unmodifiable(_liveFeed);
  String? get latestToast => _latestToast;
  int get toastSequence => _toastSequence;

  /// Computes the highest budget alert severity across active budgets (drives mascot mood & banners).
  BudgetAlertSeverity get overallBudgetSeverity {
    final active = budgetStatuses.where((b) => b.budget.isActive).toList();
    if (active.any((b) => b.severity == BudgetAlertSeverity.exceeded)) {
      return BudgetAlertSeverity.exceeded;
    }
    if (active.any((b) => b.severity == BudgetAlertSeverity.warning)) {
      return BudgetAlertSeverity.warning;
    }
    return BudgetAlertSeverity.ok;
  }

  void setStyle(SpendSenseStyle next) {
    if (_style == next) return;
    _style = next;
    // Lime Aura shines in dark mode by default when previewing Ref 2, while respecting manual toggles.
    notifyListeners();
  }

  void toggleThemeMode() {
    _themeMode =
        _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    notifyListeners();
  }

  void setThemeMode(ThemeMode mode) {
    if (_themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();
  }

  void setSelectedTab(int index) {
    if (_selectedTab == index) return;
    _selectedTab = index;
    _tabVisitCount++;
    notifyListeners();
  }

  void toggleBalanceHidden() {
    _balanceHidden = !_balanceHidden;
    notifyListeners();
  }

  Future<void> setSelectedPeriod(BudgetPeriod period) async {
    _userPickedPeriod = true;
    if (_selectedPeriod == period) return;
    _selectedPeriod = period;
    notifyListeners();
    await refreshAll(silent: true);
  }

  void _emitToast(String message) {
    _latestToast = message;
    _toastSequence++;
    notifyListeners();
  }

  void _subscribeEvents() {
    _eventSub = _backend.events.listen(
          (event) {
        if (_suppressEventRefresh) return;

        final line = switch (event) {
          TransactionIngestedEvent(:final transaction, :final totalLatencyMs) =>
          '${transaction.type == TransactionType.inflow ? "+" : "-"}₱${transaction.amount.toStringAsFixed(2)} • ${transaction.merchant} (${totalLatencyMs.toStringAsFixed(1)} ms)',
          BudgetAlertEvent(:final budgetStatus) =>
          'Budget ${budgetStatus.severity.wireValue}: ${budgetStatus.budget.name} (${budgetStatus.utilizationPercent.toStringAsFixed(0)}%)',
          WalletUpdatedEvent(:final wallet) =>
          '${wallet.name} balance → ₱${wallet.balance.toStringAsFixed(2)}',
          WalletDeletedEvent(:final walletId) =>
          'Deleted wallet #$walletId',
          SmsIgnoredEvent(:final senderId, :final reason) =>
          'Ignored ($senderId): $reason',
          InboxImportCompletedEvent(:final result) =>
          'Imported ${result.importedCount} receipts from ${result.scannedCount} SMS',
          TransactionUpdatedEvent(:final transaction) =>
          'Updated ${transaction.merchant}',
          TransactionDeletedEvent(:final transactionId) =>
          'Deleted transaction #$transactionId',
          DataClearedEvent() => 'Database reset cleanly',
          UnknownBackendEvent(:final eventType) => 'Event: $eventType',
        };

        _liveFeed.insert(0, line);
        if (_liveFeed.length > 25) _liveFeed.removeLast();

        if (event is BudgetAlertEvent) {
          _emitToast(
            'Budget ${event.budgetStatus.severity.wireValue}: '
                '${event.budgetStatus.budget.name} at '
                '${event.budgetStatus.utilizationPercent.toStringAsFixed(0)}%',
          );
        } else if (event is TransactionIngestedEvent &&
            event.transaction.source == TransactionSource.smsAuto) {
          _emitToast(
            'Auto-captured ₱${event.transaction.amount.toStringAsFixed(2)} '
                'from ${event.transaction.merchant}',
          );
        }

        refreshAll(silent: true);
      },
      onError: (Object err) {
        _error = 'EventChannel error: $err';
        notifyListeners();
      },
    );
  }

  Future<void> refreshAll({bool silent = false}) async {
    if (!silent) {
      _loading = true;
      _error = null;
      notifyListeners();
    }
    try {
      final results = await Future.wait([
        _backend.getDashboardSummary(period: _selectedPeriod),
        _backend.getTransactions(limit: 150),
        _backend.getSampleSmsTemplates(),
        _backend.getDiagnostics(),
        _backend.checkPermissions(),
      ]);
      var summary = results[0] as DashboardSummaryModel;
      _transactions = results[1] as List<TransactionModel>;
      _sampleTemplates = results[2] as List<SampleSmsTemplateModel>;
      _diagnostics = results[3] as BackendDiagnosticsModel;
      _permissions = results[4] as PermissionStatusModel;

      if (!_userPickedPeriod &&
          _selectedPeriod == BudgetPeriod.weekly &&
          summary.periodOutflow == 0.0 &&
          summary.totalTransactionCount > 0) {
        try {
          final allTimeSummary = await _backend.getDashboardSummary(
            period: BudgetPeriod.allTime,
          );
          _selectedPeriod = BudgetPeriod.allTime;
          summary = allTimeSummary;
        } catch (_) {
          _selectedPeriod = BudgetPeriod.allTime;
        }
      }
      _dashboard = _selectedPeriod == BudgetPeriod.allTime
          ? _withAllTimeFallback(summary, _transactions)
          : summary;
      _loading = false;
      _error = null;
    } catch (e) {
      _error = '$e';
      _loading = false;
    }
    notifyListeners();
  }

  DashboardSummaryModel _withAllTimeFallback(
    DashboardSummaryModel summary,
    List<TransactionModel> transactions,
  ) {
    if (summary.categoryBreakdown.isNotEmpty || transactions.isEmpty) {
      return summary;
    }

    double inflow = 0.0;
    double outflow = 0.0;
    final byCategory = <ExpenseCategory, (double total, int count)>{};

    for (final tx in transactions) {
      if (tx.type == TransactionType.inflow) {
        inflow += tx.amount;
      } else {
        outflow += tx.amount;
        final prev = byCategory[tx.category];
        byCategory[tx.category] = (
          (prev?.$1 ?? 0.0) + tx.amount,
          (prev?.$2 ?? 0) + 1,
        );
      }
    }

    if (outflow <= 0.0 && inflow <= 0.0) {
      return summary;
    }

    final breakdown = byCategory.entries.map((entry) {
      final amount = entry.value.$1;
      final count = entry.value.$2;
      final pct = outflow > 0.0 ? (amount / outflow) * 100.0 : 0.0;
      return CategoryTotalModel(
        category: entry.key,
        totalAmount: amount,
        transactionCount: count,
        percentageOfOutflow: pct,
      );
    }).toList()
      ..sort((a, b) => b.totalAmount.compareTo(a.totalAmount));

    return DashboardSummaryModel(
      totalBalance: summary.totalBalance,
      periodInflow: inflow,
      periodOutflow: outflow,
      netCashFlow: inflow - outflow,
      periodStart: summary.periodStart,
      periodEnd: summary.periodEnd,
      totalTransactionCount: summary.totalTransactionCount,
      pendingReviewCount: summary.pendingReviewCount,
      wallets: summary.wallets,
      categoryBreakdown: breakdown,
      budgetStatuses: summary.budgetStatuses,
    );
  }

  // ---------------------------------------------------------------------------
  // Backend Mutations
  // ---------------------------------------------------------------------------

  Future<PermissionStatusModel> requestSmsPermissions() async {
    final status = await _backend.requestSmsPermissions();
    _permissions = status;
    notifyListeners();
    return status;
  }

  Future<PermissionStatusModel> requestNotificationPermission() async {
    final status = await _backend.requestNotificationPermission();
    _permissions = status;
    notifyListeners();
    return status;
  }

  Future<WalletModel> createWallet({
    required String name,
    required WalletType type,
    double initialBalance = 0.0,
    String? providerTag,
  }) async {
    final wallet = await _backend.createWallet(
      name: name,
      type: type,
      initialBalance: initialBalance,
      providerTag: providerTag,
    );
    await refreshAll(silent: true);
    _emitToast('Created wallet "${wallet.name}"');
    return wallet;
  }

  Future<WalletModel> updateWalletBalance(
    int walletId,
    double newBalance,
  ) async {
    final wallet = await _backend.updateWalletBalance(
      walletId: walletId,
      newBalance: newBalance,
    );
    await refreshAll(silent: true);
    _emitToast(
      '${wallet.name} balance set to ₱${wallet.balance.toStringAsFixed(2)}',
    );
    return wallet;
  }

  Future<bool> deleteWallet(int walletId) async {
    final ok = await _backend.deleteWallet(walletId);
    await refreshAll(silent: true);
    return ok;
  }

  Future<ManualTransactionResult> addManualTransaction({
    required int walletId,
    required double amount,
    required TransactionType type,
    required ExpenseCategory category,
    required String merchant,
    String? note,
    DateTime? timestamp,
  }) async {
    final res = await _backend.addManualTransaction(
      walletId: walletId,
      amount: amount,
      type: type,
      category: category,
      merchant: merchant,
      note: note,
      timestamp: timestamp,
    );
    await refreshAll(silent: true);
    _emitToast(
      'Logged ${type == TransactionType.inflow ? "+" : "-"}₱${amount.toStringAsFixed(2)} • ${res.transaction.merchant}',
    );
    return res;
  }

  Future<TransactionModel> updateTransaction({
    required int transactionId,
    int? walletId,
    double? amount,
    TransactionType? type,
    ExpenseCategory? category,
    String? merchant,
    String? note,
    bool? needsReview,
  }) async {
    final tx = await _backend.updateTransaction(
      transactionId: transactionId,
      walletId: walletId,
      amount: amount,
      type: type,
      category: category,
      merchant: merchant,
      note: note,
      needsReview: needsReview,
    );
    await refreshAll(silent: true);
    _emitToast('Updated ${tx.merchant}');
    return tx;
  }

  Future<bool> deleteTransaction(int transactionId) async {
    final ok = await _backend.deleteTransaction(transactionId);
    await refreshAll(silent: true);
    if (ok) _emitToast('Transaction deleted');
    return ok;
  }

  Future<String?> decryptRawSms(int transactionId) {
    return _backend.decryptRawSms(transactionId);
  }

  Future<BudgetStatusModel> upsertBudget({
    int? id,
    required String name,
    ExpenseCategory? category,
    required double limitAmount,
    BudgetPeriod period = BudgetPeriod.weekly,
    double warningThresholdPercent = 80.0,
    double criticalThresholdPercent = 100.0,
    bool isActive = true,
  }) async {
    final status = await _backend.upsertBudget(
      id: id,
      name: name,
      category: category,
      limitAmount: limitAmount,
      period: period,
      warningThresholdPercent: warningThresholdPercent,
      criticalThresholdPercent: criticalThresholdPercent,
      isActive: isActive,
    );
    await refreshAll(silent: true);
    _emitToast('Saved budget "${status.budget.name}"');
    return status;
  }

  Future<bool> deleteBudget(int budgetId) async {
    final ok = await _backend.deleteBudget(budgetId);
    await refreshAll(silent: true);
    if (ok) _emitToast('Budget removed');
    return ok;
  }

  Future<SmsIngestionResultModel> simulateSms({
    required String sender,
    required String body,
  }) async {
    final res = await _backend.simulateSms(sender: sender, body: body);
    await refreshAll(silent: true);
    if (res.accepted && res.transaction != null) {
      _emitToast(
        'Parsed ${res.transaction!.merchant} (₱${res.transaction!.amount.toStringAsFixed(2)}) in ${res.totalLatencyMs.toStringAsFixed(1)} ms',
      );
    } else {
      _emitToast('Ignored SMS: ${res.ignoredReason ?? "Unrecognized"}');
    }
    return res;
  }

  Future<InboxImportResultModel> importInboxSms({
    int lookbackDays = 30,
  }) async {
    _busy = true;
    notifyListeners();
    try {
      final res = await _backend.importInboxSms(lookbackDays: lookbackDays);
      await refreshAll(silent: true);
      if (res.importedCount > 0 &&
          _selectedPeriod != BudgetPeriod.allTime &&
          (_dashboard?.periodOutflow ?? 0.0) == 0.0) {
        _selectedPeriod = BudgetPeriod.allTime;
        await refreshAll(silent: true);
      }
      _emitToast(
        'Imported ${res.importedCount} receipts from ${res.scannedCount} SMS (${res.duplicateCount} dup)',
      );
      return res;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<int> seedBenchmarkData({int count = 500}) async {
    _busy = true;
    notifyListeners();
    try {
      final inserted = await _backend.seedBenchmarkData(count: count);
      await refreshAll(silent: true);
      _emitToast('Seeded $inserted benchmark rows');
      return inserted;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<void> clearAllData() async {
    _busy = true;
    notifyListeners();
    try {
      await _backend.clearAllData(reseedDefaults: true);
      _liveFeed.clear();
      await refreshAll(silent: true);
      _emitToast('Cleared database & reset default wallets');
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  /// Deletes ONLY fake/simulated/demo/benchmark transactions while preserving
  /// all real SMS scanned on the phone (`SMS_AUTO`, `SMS_INBOX_IMPORT`) and real user manual entries.
  ///
  /// Uses the backend's atomic `clearFakeTransactions` so all fake/demo/benchmark rows
  /// are removed and wallet balances reversed in a single SQLite transaction.
  Future<int> clearFakeData() async {
    if (_busy) return 0;
    _busy = true;
    _suppressEventRefresh = true;
    notifyListeners();
    try {
      final removedCount = await _backend.clearFakeTransactions();

      await refreshAll(silent: true);
      if (removedCount == 0) {
        _emitToast('No fake or simulated entries found (real SMS untouched)');
      } else {
        _emitToast(
          'Removed $removedCount fake/demo entries (real scanned SMS kept)',
        );
      }
      return removedCount;
    } finally {
      await Future<void>.delayed(const Duration(milliseconds: 80));
      _suppressEventRefresh = false;
      _busy = false;
      notifyListeners();
    }
  }

  /// Populates a realistic Filipino student demo dataset without wiping any real
  /// SMS already scanned on the phone. Every demo entry can be cleanly removed via [clearFakeData].
  Future<void> loadDemoStudentData() async {
    if (_busy) return;
    _busy = true;
    _suppressEventRefresh = true;
    notifyListeners();
    try {
      final freshWallets = await _backend.getWallets();
      WalletModel findWallet(String tag) => freshWallets.firstWhere(
            (w) =>
        w.providerTag.toUpperCase() == tag ||
            w.name.toUpperCase() == tag,
        orElse: () => freshWallets.first,
      );

      final cash = findWallet('CASH');
      final maya = findWallet('MAYA');
      final grabPay = findWallet('GRABPAY');
      final now = DateTime.now();

      final inflowCategory = ExpenseCategory.values.firstWhere(
            (c) =>
        c.name.toLowerCase() == 'income' ||
            c.name.toLowerCase() == 'inflow' ||
            c.name.toLowerCase() == 'allowance' ||
            c.name.toLowerCase() == 'other' ||
            c.name.toLowerCase() == 'misc',
        orElse: () => ExpenseCategory.values.last,
      );

      // Seed tagged demo inflows for wallets without SMS inflows so every wallet stays positive.
      await _backend.addManualTransaction(
        walletId: cash.id,
        amount: 1000.0,
        type: TransactionType.inflow,
        category: inflowCategory,
        merchant: 'Weekly Cash Allowance',
        note: '[DEMO] Cash allowance',
        timestamp: now.subtract(const Duration(days: 3, hours: 3)),
      );
      await _backend.addManualTransaction(
        walletId: maya.id,
        amount: 1500.0,
        type: TransactionType.inflow,
        category: inflowCategory,
        merchant: 'Maya Cash-In',
        note: '[DEMO] Maya cash-in',
        timestamp: now.subtract(const Duration(days: 3, hours: 1)),
      );
      await _backend.addManualTransaction(
        walletId: grabPay.id,
        amount: 500.0,
        type: TransactionType.inflow,
        category: inflowCategory,
        merchant: 'GrabPay Top-Up',
        note: '[DEMO] GrabPay top-up',
        timestamp: now.subtract(const Duration(days: 2, hours: 6)),
      );

      // Demo SMS omit "New Balance:" so balances adjust incrementally and reverse cleanly on Clear Fake Data.
      final demoSms = [
        (
        'GCash',
        'You have received PHP 2,500.00 of GCash from MOM ALLOWANCE (09171234567). Ref. No. DEMO1001.',
        now.subtract(const Duration(days: 3, hours: 2)),
        ),
        (
        'BPI',
        'BPI: PHP 3,500.00 has been credited to your account ending 9012 from SCHOLARSHIP STIPEND. Ref: DEMO1002.',
        now.subtract(const Duration(days: 2, hours: 5)),
        ),
        (
        'GCash',
        'You have paid PHP 185.00 to JOLLIBEE ALANGILAN via GCash. Ref. No. DEMO1003.',
        now.subtract(const Duration(days: 2, hours: 1)),
        ),
        (
        'Maya',
        'Your Maya Visa card ending in 4321 was charged PHP 395.00 at NATIONAL BOOK STORE SM BATANGAS. Ref No: DEMO1004.',
        now.subtract(const Duration(days: 1, hours: 7)),
        ),
        (
        'GrabPay',
        'GrabPay: You paid PHP 165.00 to GrabCar. Ref: DEMO1005.',
        now.subtract(const Duration(days: 1, hours: 4)),
        ),
        (
        'Maya',
        'You paid PHP 210.00 to STARBUCKS BATANGAS using Maya. Ref No: DEMO1006.',
        now.subtract(const Duration(hours: 18)),
        ),
        (
        'GCash',
        'You have bought Load worth PHP 99.00 for 09171234567. Ref. No. DEMO1007.',
        now.subtract(const Duration(hours: 11)),
        ),
        (
        'BDO Alert',
        'BDO Alert: PHP 320.00 was debited from your acct ending 5678 for POS Purchase at WATSONS SM BATANGAS. Ref: DEMO1008.',
        now.subtract(const Duration(hours: 6)),
        ),
        (
        'UnionBank',
        'UnionBank: PHP 88.00 spent at ANGKAS using card ending 1122. Ref: DEMO1009.',
        now.subtract(const Duration(hours: 2)),
        ),
      ];

      for (final (sender, body, ts) in demoSms) {
        await _backend.simulateSms(sender: sender, body: body, timestamp: ts);
      }

      // Add tagged demo cash expenses so Clear Fake Data removes them without touching real manual logs.
      await _backend.addManualTransaction(
        walletId: cash.id,
        amount: 65.0,
        type: TransactionType.outflow,
        category: ExpenseCategory.food,
        merchant: 'BSU Campus Canteen',
        note: '[DEMO] Silog lunch',
        timestamp: now.subtract(const Duration(hours: 9)),
      );
      await _backend.addManualTransaction(
        walletId: cash.id,
        amount: 45.0,
        type: TransactionType.outflow,
        category: ExpenseCategory.transport,
        merchant: 'Alangilan Jeepney Fare',
        note: '[DEMO] Round-trip commute',
        timestamp: now.subtract(const Duration(hours: 4)),
      );
      await _backend.addManualTransaction(
        walletId: cash.id,
        amount: 149.0,
        type: TransactionType.outflow,
        category: ExpenseCategory.entertainment,
        merchant: 'Spotify Student',
        note: '[DEMO] Monthly music plan',
        timestamp: now.subtract(const Duration(hours: 1)),
      );

      if (budgetStatuses.isEmpty) {
        await _backend.upsertBudget(
          name: 'Weekly Allowance Cap',
          category: null,
          limitAmount: 2500.0,
          period: BudgetPeriod.weekly,
        );
        await _backend.upsertBudget(
          name: 'Food & Coffee',
          category: ExpenseCategory.food,
          limitAmount: 600.0,
          period: BudgetPeriod.weekly,
        );
        await _backend.upsertBudget(
          name: 'Commute & Rides',
          category: ExpenseCategory.transport,
          limitAmount: 350.0,
          period: BudgetPeriod.weekly,
        );
      }

      await refreshAll(silent: true);
      _emitToast('Loaded demo student data (existing scanned SMS kept)');
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _eventSub?.cancel();
    super.dispose();
  }
}
