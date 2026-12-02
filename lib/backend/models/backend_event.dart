import 'budget_model.dart';
import 'transaction_model.dart';
import 'wallet_model.dart';

/// Real-time events pushed from SpendSense's native Kotlin core over `EventChannel`.
sealed class SpendSenseEvent {
  const SpendSenseEvent({required this.timestamp});

  final DateTime timestamp;

  static SpendSenseEvent fromMap(Map<Object?, Object?> map) {
    final eventType = (map['eventType'] as String?) ?? '';
    final ts = DateTime.fromMillisecondsSinceEpoch(
      ((map['timestamp'] as num?) ?? 0).toInt(),
    );
    final payload =
        (map['payload'] as Map<Object?, Object?>?) ?? const <Object?, Object?>{};

    switch (eventType) {
      case 'TRANSACTION_INGESTED':
        final rawWallet = payload['wallet'] as Map<Object?, Object?>?;
        return TransactionIngestedEvent(
          timestamp: ts,
          transaction: TransactionModel.fromMap(
            payload['transaction'] as Map<Object?, Object?>,
          ),
          wallet: rawWallet != null ? WalletModel.fromMap(rawWallet) : null,
          totalLatencyMs:
              ((payload['totalLatencyMs'] as num?) ?? 0.0).toDouble(),
        );
      case 'TRANSACTION_UPDATED':
        return TransactionUpdatedEvent(
          timestamp: ts,
          transaction: TransactionModel.fromMap(
            payload['transaction'] as Map<Object?, Object?>,
          ),
        );
      case 'TRANSACTION_DELETED':
        return TransactionDeletedEvent(
          timestamp: ts,
          transactionId: ((payload['transactionId'] as num?) ?? 0).toInt(),
          walletId: ((payload['walletId'] as num?) ?? 0).toInt(),
        );
      case 'WALLET_UPDATED':
        return WalletUpdatedEvent(
          timestamp: ts,
          wallet: WalletModel.fromMap(
            payload['wallet'] as Map<Object?, Object?>,
          ),
        );
      case 'WALLET_DELETED':
        return WalletDeletedEvent(
          timestamp: ts,
          walletId: ((payload['walletId'] as num?) ?? 0).toInt(),
        );
      case 'BUDGET_ALERT':
        return BudgetAlertEvent(
          timestamp: ts,
          budgetStatus: BudgetStatusModel.fromMap(
            payload['budgetStatus'] as Map<Object?, Object?>,
          ),
          triggeringTransactionId:
              (payload['triggeringTransactionId'] as num?)?.toInt(),
        );
      case 'SMS_IGNORED':
        return SmsIgnoredEvent(
          timestamp: ts,
          senderId: (payload['senderId'] as String?) ?? '',
          reason: (payload['reason'] as String?) ?? '',
          isDuplicate: (payload['isDuplicate'] as bool?) ?? false,
        );
      case 'DATA_CLEARED':
        return DataClearedEvent(
          timestamp: ts,
          reseededWallets: (payload['reseededWallets'] as bool?) ?? true,
        );
      case 'INBOX_IMPORT_COMPLETED':
        return InboxImportCompletedEvent(
          timestamp: ts,
          result: InboxImportResultModel.fromMap(payload),
        );
      default:
        return UnknownBackendEvent(
          timestamp: ts,
          eventType: eventType,
          rawPayload: payload,
        );
    }
  }
}

final class TransactionIngestedEvent extends SpendSenseEvent {
  const TransactionIngestedEvent({
    required super.timestamp,
    required this.transaction,
    this.wallet,
    required this.totalLatencyMs,
  });

  final TransactionModel transaction;
  final WalletModel? wallet;
  final double totalLatencyMs;
}

final class TransactionUpdatedEvent extends SpendSenseEvent {
  const TransactionUpdatedEvent({
    required super.timestamp,
    required this.transaction,
  });

  final TransactionModel transaction;
}

final class TransactionDeletedEvent extends SpendSenseEvent {
  const TransactionDeletedEvent({
    required super.timestamp,
    required this.transactionId,
    required this.walletId,
  });

  final int transactionId;
  final int walletId;
}

final class WalletUpdatedEvent extends SpendSenseEvent {
  const WalletUpdatedEvent({
    required super.timestamp,
    required this.wallet,
  });

  final WalletModel wallet;
}

final class WalletDeletedEvent extends SpendSenseEvent {
  const WalletDeletedEvent({
    required super.timestamp,
    required this.walletId,
  });

  final int walletId;
}

final class BudgetAlertEvent extends SpendSenseEvent {
  const BudgetAlertEvent({
    required super.timestamp,
    required this.budgetStatus,
    this.triggeringTransactionId,
  });

  final BudgetStatusModel budgetStatus;
  final int? triggeringTransactionId;
}

final class SmsIgnoredEvent extends SpendSenseEvent {
  const SmsIgnoredEvent({
    required super.timestamp,
    required this.senderId,
    required this.reason,
    required this.isDuplicate,
  });

  final String senderId;
  final String reason;
  final bool isDuplicate;
}

final class DataClearedEvent extends SpendSenseEvent {
  const DataClearedEvent({
    required super.timestamp,
    required this.reseededWallets,
  });

  final bool reseededWallets;
}

final class InboxImportCompletedEvent extends SpendSenseEvent {
  const InboxImportCompletedEvent({
    required super.timestamp,
    required this.result,
  });

  final InboxImportResultModel result;
}

final class UnknownBackendEvent extends SpendSenseEvent {
  const UnknownBackendEvent({
    required super.timestamp,
    required this.eventType,
    required this.rawPayload,
  });

  final String eventType;
  final Map<Object?, Object?> rawPayload;
}
