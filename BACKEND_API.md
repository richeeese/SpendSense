# SpendSense Backend & Platform Channel Reference

This file documents the native Kotlin backend and how the Flutter layer talks to it over Android Platform Channels.

## Overview

```text
GSM SMS / Inbox / Simulator
  -> SmsBroadcastReceiver / SmsInboxScanner
  -> SmsIngestionPipeline (SmsSenderRegistry + SmsRegexParser + HybridExpenseClassifier)
  -> SpendSenseRepository (Room + SQLCipher + Android KeyStore AES-256-GCM + BudgetAlertEngine)
  -> SpendSenseViewModel (StateFlow / SharedFlow)
  -> FlutterBridgeHandler (MethodChannel + EventChannel)
  -> lib/backend/ (SpendSensePlatformService + Dart models)
```

- Release `AndroidManifest.xml` omits `INTERNET` and `ACCESS_NETWORK_STATE`, and sets `allowBackup="false"` and `usesCleartextTraffic="false"`.
- `KeyStoreManager` stores a 256-bit AES-GCM master key in Android KeyStore (StrongBox when available, TEE fallback). `DatabasePassphraseProvider` wraps the 256-bit SQLCipher passphrase with that key, and raw SMS strings are also encrypted with AES-256-GCM.
- Targets `minSdk = 26` (Android 8.0+) up to Android 14+.

## Dart Usage

Import the barrel file in any controller or widget:

```dart
import 'package:spendsense/backend/spendsense_backend.dart';

final backend = SpendSensePlatformService.instance;
```

### Listening to native events

```dart
final subscription = backend.events.listen((event) {
  switch (event) {
    case TransactionIngestedEvent(:final transaction, :final totalLatencyMs):
      break;
    case BudgetAlertEvent(:final budgetStatus):
      break;
    case WalletUpdatedEvent(:final wallet):
      break;
    case WalletDeletedEvent(:final walletId):
    case TransactionUpdatedEvent(:final transaction):
    case TransactionDeletedEvent():
    case SmsIgnoredEvent(:final senderId, :final reason):
    case DataClearedEvent():
    case InboxImportCompletedEvent():
    case UnknownBackendEvent():
      break;
  }
});
```

### Permissions

```dart
final status = await backend.checkPermissions();
if (!status.allSmsPermissionsGranted) {
  await backend.requestSmsPermissions();
}
if (!status.notificationsGranted) {
  await backend.requestNotificationPermission();
}
```

### Common calls

```dart
final dashboard = await backend.getDashboardSummary(period: BudgetPeriod.weekly);

final result = await backend.addManualTransaction(
  walletId: dashboard.wallets.first.id,
  amount: 75.0,
  type: TransactionType.outflow,
  category: ExpenseCategory.food,
  merchant: 'Campus Canteen',
  note: 'Lunch',
);

final budgetStatus = await backend.upsertBudget(
  name: 'Weekly Food Budget',
  category: ExpenseCategory.food,
  limitAmount: 1000.0,
  period: BudgetPeriod.weekly,
  warningThresholdPercent: 80.0,
  criticalThresholdPercent: 100.0,
);

await backend.updateTransaction(
  transactionId: tx.id,
  merchant: 'Corrected Merchant Name',
  category: ExpenseCategory.education,
  needsReview: false,
);
```

### SMS Simulator

```dart
final templates = await backend.getSampleSmsTemplates();
final ingestion = await backend.simulateSms(
  sender: templates.first.sender,
  body: templates.first.body,
);
```

## Channel Contract

- MethodChannel: `com.group6.spendsense/backend`
- EventChannel: `com.group6.spendsense/events`

| Method | Arguments | Returns |
|---|---|---|
| `getDashboardSummary` | `period?: DAILY \| WEEKLY \| MONTHLY \| ALL_TIME` | `DashboardSummaryModel` |
| `getDiagnostics` | - | `BackendDiagnosticsModel` |
| `getCategories` | - | `List<{code, displayName}>` |
| `checkPermissions` | - | `PermissionStatusModel` |
| `requestSmsPermissions` | - | `PermissionStatusModel` |
| `requestNotificationPermission` | - | `PermissionStatusModel` |
| `getWallets` | - | `List<WalletModel>` |
| `createWallet` | `name, type, initialBalance?, providerTag?` | `WalletModel` |
| `updateWallet` | `walletId, name?, type?, balance?` | `WalletModel` |
| `updateWalletBalance` | `walletId, newBalance` | `WalletModel` |
| `deleteWallet` | `walletId` (custom wallets only) | `bool` |
| `getTransactions` | `walletId?, type?, category?, startMillis?, endMillis?, needsReview?, searchQuery?, limit?, offset?` | `List<TransactionModel>` |
| `addManualTransaction` | `walletId, amount, type, category, merchant, note?, timestamp?` | `ManualTransactionResult` |
| `updateTransaction` | `transactionId, walletId?, amount?, type?, category?, merchant?, note?, timestamp?, needsReview?` | `TransactionModel` |
| `deleteTransaction` | `transactionId` | `bool` |
| `decryptRawSms` | `transactionId` | `String?` |
| `getBudgetStatuses` | - | `List<BudgetStatusModel>` |
| `upsertBudget` | `id?, name, category?, limitAmount, period, warningThresholdPercent?, criticalThresholdPercent?, isActive?` | `BudgetStatusModel` |
| `deleteBudget` | `budgetId` | `bool` |
| `getSampleSmsTemplates` | - | `List<SampleSmsTemplateModel>` |
| `simulateSms` | `sender, body, timestamp?` | `SmsIngestionResultModel` |
| `importInboxSms` | `lookbackDays?` (default `30`), `maxMessages?` (default `500`) | `InboxImportResultModel` |
| `seedBenchmarkData` | `count?` (default `500`) | `int` |
| `clearFakeTransactions` | - | `int` (deleted fake/demo/benchmark rows; keeps real SMS) |
| `clearAllData` | `reseedDefaults?` (default `true`) | `bool` |

## Verification Commands

```powershell
cd android
.\gradlew.bat testDebugUnitTest

cd ..
dart analyze lib/backend
```

To plug in a trained TFLite model later, place `spendsense_classifier.tflite` under `android/app/src/main/assets/`, add the TensorFlow Lite dependency in `android/app/build.gradle.kts`, and fill in inference inside `TfliteExpenseClassifier.kt`. `HybridExpenseClassifier` picks it up automatically and falls back to the rule-based classifier otherwise.
