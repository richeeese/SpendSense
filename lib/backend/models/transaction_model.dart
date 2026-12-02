import 'budget_model.dart';
import 'enums.dart';

class TransactionModel {
  const TransactionModel({
    required this.id,
    required this.walletId,
    required this.amount,
    required this.currency,
    required this.type,
    required this.category,
    required this.merchant,
    this.note,
    this.referenceId,
    required this.source,
    this.senderId,
    this.rawSmsPreview,
    required this.hasEncryptedRawSms,
    this.remainingBalance,
    required this.timestamp,
    required this.needsReview,
    required this.confidence,
    required this.processingLatencyMs,
    required this.simSubscriptionId,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final int walletId;
  final double amount;
  final String currency;
  final TransactionType type;
  final ExpenseCategory category;
  final String merchant;
  final String? note;
  final String? referenceId;
  final TransactionSource source;
  final String? senderId;
  final String? rawSmsPreview;
  final bool hasEncryptedRawSms;
  final double? remainingBalance;
  final DateTime timestamp;
  final bool needsReview;
  final double confidence;
  final double processingLatencyMs;
  final int simSubscriptionId;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory TransactionModel.fromMap(Map<Object?, Object?> map) {
    return TransactionModel(
      id: (map['id'] as num).toInt(),
      walletId: (map['walletId'] as num).toInt(),
      amount: ((map['amount'] as num?) ?? 0).toDouble(),
      currency: (map['currency'] as String?) ?? 'PHP',
      type: TransactionType.fromWire(map['type'] as String?),
      category: ExpenseCategory.fromWire(map['category'] as String?),
      merchant: (map['merchant'] as String?) ?? '',
      note: map['note'] as String?,
      referenceId: map['referenceId'] as String?,
      source: TransactionSource.fromWire(map['source'] as String?),
      senderId: map['senderId'] as String?,
      rawSmsPreview: map['rawSmsPreview'] as String?,
      hasEncryptedRawSms: (map['hasEncryptedRawSms'] as bool?) ?? false,
      remainingBalance: (map['remainingBalance'] as num?)?.toDouble(),
      timestamp: DateTime.fromMillisecondsSinceEpoch(
        ((map['timestamp'] as num?) ?? 0).toInt(),
      ),
      needsReview: (map['needsReview'] as bool?) ?? false,
      confidence: ((map['confidence'] as num?) ?? 1.0).toDouble(),
      processingLatencyMs:
          ((map['processingLatencyMs'] as num?) ?? 0.0).toDouble(),
      simSubscriptionId: ((map['simSubscriptionId'] as num?) ?? -1).toInt(),
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        ((map['createdAt'] as num?) ?? 0).toInt(),
      ),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(
        ((map['updatedAt'] as num?) ?? 0).toInt(),
      ),
    );
  }
}

class ManualTransactionResult {
  const ManualTransactionResult({
    required this.transaction,
    required this.triggeredAlerts,
  });

  final TransactionModel transaction;
  final List<BudgetStatusModel> triggeredAlerts;

  factory ManualTransactionResult.fromMap(Map<Object?, Object?> map) {
    final rawAlerts = (map['triggeredAlerts'] as List<Object?>?) ?? const [];
    return ManualTransactionResult(
      transaction: TransactionModel.fromMap(
        map['transaction'] as Map<Object?, Object?>,
      ),
      triggeredAlerts: rawAlerts
          .whereType<Map<Object?, Object?>>()
          .map(BudgetStatusModel.fromMap)
          .toList(),
    );
  }
}

class SmsIngestionResultModel {
  const SmsIngestionResultModel({
    required this.accepted,
    this.ignoredReason,
    required this.isDuplicate,
    this.transaction,
    required this.triggeredAlerts,
    required this.totalLatencyMs,
    required this.parsingLatencyMs,
    required this.classificationLatencyMs,
  });

  final bool accepted;
  final String? ignoredReason;
  final bool isDuplicate;
  final TransactionModel? transaction;
  final List<BudgetStatusModel> triggeredAlerts;
  final double totalLatencyMs;
  final double parsingLatencyMs;
  final double classificationLatencyMs;

  factory SmsIngestionResultModel.fromMap(Map<Object?, Object?> map) {
    final rawTx = map['transaction'] as Map<Object?, Object?>?;
    final rawAlerts = (map['triggeredAlerts'] as List<Object?>?) ?? const [];
    return SmsIngestionResultModel(
      accepted: (map['accepted'] as bool?) ?? false,
      ignoredReason: map['ignoredReason'] as String?,
      isDuplicate: (map['isDuplicate'] as bool?) ?? false,
      transaction: rawTx != null ? TransactionModel.fromMap(rawTx) : null,
      triggeredAlerts: rawAlerts
          .whereType<Map<Object?, Object?>>()
          .map(BudgetStatusModel.fromMap)
          .toList(),
      totalLatencyMs: ((map['totalLatencyMs'] as num?) ?? 0.0).toDouble(),
      parsingLatencyMs: ((map['parsingLatencyMs'] as num?) ?? 0.0).toDouble(),
      classificationLatencyMs:
          ((map['classificationLatencyMs'] as num?) ?? 0.0).toDouble(),
    );
  }
}

class InboxImportResultModel {
  const InboxImportResultModel({
    required this.scannedCount,
    required this.importedCount,
    required this.duplicateCount,
    required this.ignoredCount,
    required this.durationMs,
    required this.lookbackDays,
  });

  final int scannedCount;
  final int importedCount;
  final int duplicateCount;
  final int ignoredCount;
  final double durationMs;
  final int lookbackDays;

  factory InboxImportResultModel.fromMap(Map<Object?, Object?> map) {
    return InboxImportResultModel(
      scannedCount: ((map['scannedCount'] as num?) ?? 0).toInt(),
      importedCount: ((map['importedCount'] as num?) ?? 0).toInt(),
      duplicateCount: ((map['duplicateCount'] as num?) ?? 0).toInt(),
      ignoredCount: ((map['ignoredCount'] as num?) ?? 0).toInt(),
      durationMs: ((map['durationMs'] as num?) ?? 0.0).toDouble(),
      lookbackDays: ((map['lookbackDays'] as num?) ?? 30).toInt(),
    );
  }
}
