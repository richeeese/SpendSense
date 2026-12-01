import 'enums.dart';

class SampleSmsTemplateModel {
  const SampleSmsTemplateModel({
    required this.id,
    required this.label,
    required this.provider,
    required this.sender,
    required this.body,
    required this.expectedType,
    required this.expectedCategory,
  });

  final String id;
  final String label;
  final String provider;
  final String sender;
  final String body;
  final TransactionType expectedType;
  final ExpenseCategory expectedCategory;

  factory SampleSmsTemplateModel.fromMap(Map<Object?, Object?> map) {
    return SampleSmsTemplateModel(
      id: (map['id'] as String?) ?? '',
      label: (map['label'] as String?) ?? '',
      provider: (map['provider'] as String?) ?? '',
      sender: (map['sender'] as String?) ?? '',
      body: (map['body'] as String?) ?? '',
      expectedType: TransactionType.fromWire(map['expectedType'] as String?),
      expectedCategory:
          ExpenseCategory.fromWire(map['expectedCategory'] as String?),
    );
  }
}

class BackendDiagnosticsModel {
  const BackendDiagnosticsModel({
    required this.encryptionActive,
    required this.encryptionCipher,
    required this.keyStoreHardwareBacked,
    required this.zeroNetworkPermissionEnforced,
    required this.classifierBackend,
    required this.totalTransactions,
    required this.totalWallets,
    required this.activeBudgets,
    required this.lastIngestionLatencyMs,
    required this.averageIngestionLatencyMs,
    required this.ingestionSampleCount,
  });

  final bool encryptionActive;
  final String encryptionCipher;
  final bool keyStoreHardwareBacked;
  final bool zeroNetworkPermissionEnforced;
  final String classifierBackend;
  final int totalTransactions;
  final int totalWallets;
  final int activeBudgets;
  final double lastIngestionLatencyMs;
  final double averageIngestionLatencyMs;
  final int ingestionSampleCount;

  factory BackendDiagnosticsModel.fromMap(Map<Object?, Object?> map) {
    return BackendDiagnosticsModel(
      encryptionActive: (map['encryptionActive'] as bool?) ?? false,
      encryptionCipher: (map['encryptionCipher'] as String?) ?? '',
      keyStoreHardwareBacked: (map['keyStoreHardwareBacked'] as bool?) ?? false,
      zeroNetworkPermissionEnforced:
          (map['zeroNetworkPermissionEnforced'] as bool?) ?? false,
      classifierBackend: (map['classifierBackend'] as String?) ?? '',
      totalTransactions: ((map['totalTransactions'] as num?) ?? 0).toInt(),
      totalWallets: ((map['totalWallets'] as num?) ?? 0).toInt(),
      activeBudgets: ((map['activeBudgets'] as num?) ?? 0).toInt(),
      lastIngestionLatencyMs:
          ((map['lastIngestionLatencyMs'] as num?) ?? 0.0).toDouble(),
      averageIngestionLatencyMs:
          ((map['averageIngestionLatencyMs'] as num?) ?? 0.0).toDouble(),
      ingestionSampleCount:
          ((map['ingestionSampleCount'] as num?) ?? 0).toInt(),
    );
  }
}

class PermissionStatusModel {
  const PermissionStatusModel({
    required this.receiveSmsGranted,
    required this.readSmsGranted,
    required this.notificationsGranted,
    required this.androidSdkInt,
  });

  final bool receiveSmsGranted;
  final bool readSmsGranted;
  final bool notificationsGranted;
  final int androidSdkInt;

  bool get allSmsPermissionsGranted => receiveSmsGranted && readSmsGranted;

  factory PermissionStatusModel.fromMap(Map<Object?, Object?> map) {
    return PermissionStatusModel(
      receiveSmsGranted: (map['receiveSmsGranted'] as bool?) ?? false,
      readSmsGranted: (map['readSmsGranted'] as bool?) ?? false,
      notificationsGranted: (map['notificationsGranted'] as bool?) ?? false,
      androidSdkInt: ((map['androidSdkInt'] as num?) ?? 0).toInt(),
    );
  }
}
