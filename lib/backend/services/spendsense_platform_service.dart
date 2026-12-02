import 'package:flutter/services.dart';

import '../models/backend_event.dart';
import '../models/budget_model.dart';
import '../models/dashboard_summary_model.dart';
import '../models/diagnostics_model.dart';
import '../models/enums.dart';
import '../models/transaction_model.dart';
import '../models/wallet_model.dart';

/// Flutter-friendly typed Platform Channel facade for SpendSense's native Kotlin backend.
///
/// Communicates with:
/// - `MethodChannel('com.group6.spendsense/backend')` for CRUD, dashboard queries,
///   runtime permissions, and SMS simulator operations.
/// - `EventChannel('com.group6.spendsense/events')` for real-time reactive updates
///   (SMS ingested, wallet updated, budget alert triggered, etc.).
class SpendSensePlatformService {
  SpendSensePlatformService._();

  static final SpendSensePlatformService instance =
      SpendSensePlatformService._();

  static const MethodChannel _methodChannel = MethodChannel(
    'com.group6.spendsense/backend',
  );
  static const EventChannel _eventChannel = EventChannel(
    'com.group6.spendsense/events',
  );

  Stream<SpendSenseEvent>? _cachedEventStream;

  /// Broadcast stream of real-time native backend events (live SMS capture, budget alerts,
  /// wallet balance updates, manual edits).
  Stream<SpendSenseEvent> get events {
    _cachedEventStream ??= _eventChannel
        .receiveBroadcastStream()
        .where((event) => event is Map<Object?, Object?>)
        .map((event) => SpendSenseEvent.fromMap(event as Map<Object?, Object?>))
        .asBroadcastStream();
    return _cachedEventStream!;
  }

  // ---------------------------------------------------------------------------
  // Dashboard & Diagnostics
  // ---------------------------------------------------------------------------

  Future<DashboardSummaryModel> getDashboardSummary({
    BudgetPeriod period = BudgetPeriod.weekly,
  }) async {
    final result = await _methodChannel.invokeMethod<Map<Object?, Object?>>(
      'getDashboardSummary',
      {'period': period.wireValue},
    );
    return DashboardSummaryModel.fromMap(result ?? const {});
  }

  Future<BackendDiagnosticsModel> getDiagnostics() async {
    final result = await _methodChannel.invokeMethod<Map<Object?, Object?>>(
      'getDiagnostics',
    );
    return BackendDiagnosticsModel.fromMap(result ?? const {});
  }

  // ---------------------------------------------------------------------------
  // Android Runtime Permissions
  // ---------------------------------------------------------------------------

  Future<PermissionStatusModel> checkPermissions() async {
    final result = await _methodChannel.invokeMethod<Map<Object?, Object?>>(
      'checkPermissions',
    );
    return PermissionStatusModel.fromMap(result ?? const {});
  }

  Future<PermissionStatusModel> requestSmsPermissions() async {
    final result = await _methodChannel.invokeMethod<Map<Object?, Object?>>(
      'requestSmsPermissions',
    );
    return PermissionStatusModel.fromMap(result ?? const {});
  }

  Future<PermissionStatusModel> requestNotificationPermission() async {
    final result = await _methodChannel.invokeMethod<Map<Object?, Object?>>(
      'requestNotificationPermission',
    );
    return PermissionStatusModel.fromMap(result ?? const {});
  }

  // ---------------------------------------------------------------------------
  // Wallets
  // ---------------------------------------------------------------------------

  Future<List<WalletModel>> getWallets() async {
    final result = await _methodChannel.invokeMethod<List<Object?>>(
      'getWallets',
    );
    return (result ?? const [])
        .whereType<Map<Object?, Object?>>()
        .map(WalletModel.fromMap)
        .toList();
  }

  Future<WalletModel> createWallet({
    required String name,
    required WalletType type,
    double initialBalance = 0.0,
    String? providerTag,
  }) async {
    final result = await _methodChannel.invokeMethod<Map<Object?, Object?>>(
      'createWallet',
      {
        'name': name,
        'type': type.wireValue,
        'initialBalance': initialBalance,
        'providerTag': ?providerTag,
      },
    );
    return WalletModel.fromMap(result!);
  }

  Future<WalletModel> updateWallet({
    required int walletId,
    String? name,
    WalletType? type,
    double? balance,
  }) async {
    final result = await _methodChannel.invokeMethod<Map<Object?, Object?>>(
      'updateWallet',
      {
        'walletId': walletId,
        'name': ?name,
        if (type != null) 'type': type.wireValue,
        'balance': ?balance,
      },
    );
    return WalletModel.fromMap(result!);
  }

  Future<WalletModel> updateWalletBalance({
    required int walletId,
    required double newBalance,
  }) async {
    final result = await _methodChannel.invokeMethod<Map<Object?, Object?>>(
      'updateWalletBalance',
      {
        'walletId': walletId,
        'newBalance': newBalance,
      },
    );
    return WalletModel.fromMap(result!);
  }

  Future<bool> deleteWallet(int walletId) async {
    final result = await _methodChannel.invokeMethod<bool>(
      'deleteWallet',
      {'walletId': walletId},
    );
    return result ?? false;
  }

  // ---------------------------------------------------------------------------
  // Transactions
  // ---------------------------------------------------------------------------

  Future<List<TransactionModel>> getTransactions({
    int? walletId,
    TransactionType? type,
    ExpenseCategory? category,
    DateTime? start,
    DateTime? end,
    bool? needsReview,
    String? searchQuery,
    int limit = 100,
    int offset = 0,
  }) async {
    final result = await _methodChannel.invokeMethod<List<Object?>>(
      'getTransactions',
      {
        'walletId': ?walletId,
        if (type != null) 'type': type.wireValue,
        if (category != null) 'category': category.wireValue,
        if (start != null) 'startMillis': start.millisecondsSinceEpoch,
        if (end != null) 'endMillis': end.millisecondsSinceEpoch,
        'needsReview': ?needsReview,
        'searchQuery': ?searchQuery,
        'limit': limit,
        'offset': offset,
      },
    );
    return (result ?? const [])
        .whereType<Map<Object?, Object?>>()
        .map(TransactionModel.fromMap)
        .toList();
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
    final result = await _methodChannel.invokeMethod<Map<Object?, Object?>>(
      'addManualTransaction',
      {
        'walletId': walletId,
        'amount': amount,
        'type': type.wireValue,
        'category': category.wireValue,
        'merchant': merchant,
        'note': ?note,
        if (timestamp != null) 'timestamp': timestamp.millisecondsSinceEpoch,
      },
    );
    return ManualTransactionResult.fromMap(result!);
  }

  Future<TransactionModel> updateTransaction({
    required int transactionId,
    int? walletId,
    double? amount,
    TransactionType? type,
    ExpenseCategory? category,
    String? merchant,
    String? note,
    DateTime? timestamp,
    bool? needsReview,
  }) async {
    final result = await _methodChannel.invokeMethod<Map<Object?, Object?>>(
      'updateTransaction',
      {
        'transactionId': transactionId,
        'walletId': ?walletId,
        'amount': ?amount,
        if (type != null) 'type': type.wireValue,
        if (category != null) 'category': category.wireValue,
        'merchant': ?merchant,
        'note': ?note,
        if (timestamp != null) 'timestamp': timestamp.millisecondsSinceEpoch,
        'needsReview': ?needsReview,
      },
    );
    return TransactionModel.fromMap(result!);
  }

  Future<bool> deleteTransaction(int transactionId) async {
    final result = await _methodChannel.invokeMethod<bool>(
      'deleteTransaction',
      {'transactionId': transactionId},
    );
    return result ?? false;
  }

  /// Decrypts the hardware-backed AES-256-GCM raw SMS body for a transaction on demand.
  Future<String?> decryptRawSms(int transactionId) async {
    return _methodChannel.invokeMethod<String>(
      'decryptRawSms',
      {'transactionId': transactionId},
    );
  }

  // ---------------------------------------------------------------------------
  // Budgets
  // ---------------------------------------------------------------------------

  Future<List<BudgetStatusModel>> getBudgetStatuses() async {
    final result = await _methodChannel.invokeMethod<List<Object?>>(
      'getBudgetStatuses',
    );
    return (result ?? const [])
        .whereType<Map<Object?, Object?>>()
        .map(BudgetStatusModel.fromMap)
        .toList();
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
    final result = await _methodChannel.invokeMethod<Map<Object?, Object?>>(
      'upsertBudget',
      {
        'id': ?id,
        'name': name,
        'category': category?.wireValue,
        'limitAmount': limitAmount,
        'period': period.wireValue,
        'warningThresholdPercent': warningThresholdPercent,
        'criticalThresholdPercent': criticalThresholdPercent,
        'isActive': isActive,
      },
    );
    return BudgetStatusModel.fromMap(result!);
  }

  Future<bool> deleteBudget(int budgetId) async {
    final result = await _methodChannel.invokeMethod<bool>(
      'deleteBudget',
      {'budgetId': budgetId},
    );
    return result ?? false;
  }

  // ---------------------------------------------------------------------------
  // SMS Simulator (Testing Drawer) & Evaluation Benchmarks
  // ---------------------------------------------------------------------------

  Future<List<SampleSmsTemplateModel>> getSampleSmsTemplates() async {
    final result = await _methodChannel.invokeMethod<List<Object?>>(
      'getSampleSmsTemplates',
    );
    return (result ?? const [])
        .whereType<Map<Object?, Object?>>()
        .map(SampleSmsTemplateModel.fromMap)
        .toList();
  }

  Future<SmsIngestionResultModel> simulateSms({
    required String sender,
    required String body,
    DateTime? timestamp,
  }) async {
    final result = await _methodChannel.invokeMethod<Map<Object?, Object?>>(
      'simulateSms',
      {
        'sender': sender,
        'body': body,
        if (timestamp != null) 'timestamp': timestamp.millisecondsSinceEpoch,
      },
    );
    return SmsIngestionResultModel.fromMap(result!);
  }

  /// User-initiated offline scan of historical SMS receipts from the device inbox.
  /// Personal/non-financial SMS are discarded in RAM without being persisted or logged.
  Future<InboxImportResultModel> importInboxSms({
    int lookbackDays = 30,
    int maxMessages = 500,
  }) async {
    final result = await _methodChannel.invokeMethod<Map<Object?, Object?>>(
      'importInboxSms',
      {
        'lookbackDays': lookbackDays,
        'maxMessages': maxMessages,
      },
    );
    return InboxImportResultModel.fromMap(result!);
  }

  Future<int> seedBenchmarkData({int count = 500}) async {
    final result = await _methodChannel.invokeMethod<int>(
      'seedBenchmarkData',
      {'count': count},
    );
    return result ?? 0;
  }

  /// Atomically deletes all fake/simulated/demo/benchmark transactions in a single
  /// native SQLite transaction while reversing their net wallet balance deltas.
  /// Real scanned SMS (`SMS_AUTO`, `SMS_INBOX_IMPORT`) and normal manual entries are kept.
  Future<int> clearFakeTransactions() async {
    final result = await _methodChannel.invokeMethod<int>(
      'clearFakeTransactions',
    );
    return result ?? 0;
  }

  Future<bool> clearAllData({bool reseedDefaults = true}) async {
    final result = await _methodChannel.invokeMethod<bool>(
      'clearAllData',
      {'reseedDefaults': reseedDefaults},
    );
    return result ?? false;
  }
}
