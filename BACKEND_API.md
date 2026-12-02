# SpendSense Native Kotlin Backend & Flutter Bridge Guide

This document describes the native Kotlin backend foundation built for **SpendSense – On-Device Autonomous Student Expense Tracker** (Group 6, CS 312 Mobile Computing) and how the Flutter UI/UX layer integrates with it via Android Platform Channels.

---

## 1. Architecture Summary

```
GSM Cellular Network / SMSC
        │  GSM 03.40 SMS PDU
        ▼
Android Telephony Subsystem (SMS_RECEIVED)
        │
        ▼
SmsBroadcastReceiver (Kotlin, goAsync + Dispatchers.IO, multi-part PDU reassembly)
        │  (also fed by Testing Drawer via simulateSms())
        ▼
SmsIngestionPipeline ──► SmsSenderRegistry + SmsRegexParser + HybridExpenseClassifier (TFLite-ready)
        │
        ▼
SpendSenseRepository (Encryption Bridge)
   ├── Room + SQLCipher AES-256 Database (passphrase wrapped by Android KeyStore AES-256-GCM)
   ├── Multi-wallet atomic balance sync (Cash, GCash, Maya, GrabPay, Bank + custom)
   ├── BudgetAlertEngine + BudgetNotificationHelper (offline OS notifications)
   └── SharedFlow<BackendEvent>
        │
        ▼
SpendSenseViewModel (MVVM Core StateFlow/SharedFlow)
        │
        ▼
FlutterBridgeHandler (MethodChannel + EventChannel)
        │
        ▼
lib/backend/ (Typed Dart Models + SpendSensePlatformService)
```

### Offline & Privacy Guarantees
- **Zero Network Permissions in Release:** `android/app/src/main/AndroidManifest.xml` intentionally omits `INTERNET` and `ACCESS_NETWORK_STATE`, and sets `android:allowBackup="false"` and `android:usesCleartextTraffic="false"`.
- **Hardware-Backed Encryption at Rest:** `KeyStoreManager` generates a 256-bit AES-GCM master key in Android KeyStore (StrongBox with TEE fallback). `DatabasePassphraseProvider` wraps a 256-bit random SQLCipher database key using AES-256-GCM (128-bit auth tag). Raw SMS strings are also individually encrypted via KeyStore AES-256-GCM before storage.
- **API Target:** `minSdk = 26` (Android 8.0+) up to Android 14+ (API 34+).

---

## 2. Flutter Integration Quick Start

Import the single barrel file in any Flutter widget, controller, or provider:

```dart
import 'package:spendsense/backend/spendsense_backend.dart';

final backend = SpendSensePlatformService.instance;
```

### Listening to Real-Time Native Events (`EventChannel`)

Subscribe once (e.g., in your root controller/ViewModel) to automatically react to incoming live SMS transactions, simulated SMS, wallet balance updates, and budget alerts:

```dart
final subscription = backend.events.listen((event) {
  switch (event) {
    case TransactionIngestedEvent(:final transaction, :final totalLatencyMs):
      // Refresh dashboard / show snackbar
      break;
    case BudgetAlertEvent(:final budgetStatus):
      // Highlight budget dial or display alert banner (WARNING / EXCEEDED)
      break;
    case WalletUpdatedEvent(:final wallet):
      // Update wallet card balance
      break;
    case WalletDeletedEvent(:final walletId):
    case TransactionUpdatedEvent(:final transaction):
    case TransactionDeletedEvent():
    case SmsIgnoredEvent(:final senderId, :final reason):
    case DataClearedEvent():
    case UnknownBackendEvent():
      break;
  }
});
```

### Onboarding Runtime Permissions

```dart
final status = await backend.checkPermissions();
if (!status.allSmsPermissionsGranted) {
  await backend.requestSmsPermissions();
}
if (!status.notificationsGranted) {
  await backend.requestNotificationPermission();
}
```

### Dashboard, Wallets, Manual Entry & Budgets

```dart
// 1. Load complete dashboard state (total balance, inflow/outflow, wallets, categories, budgets)
final dashboard = await backend.getDashboardSummary(period: BudgetPeriod.weekly);

// 2. Log a manual cash or e-wallet transaction
final result = await backend.addManualTransaction(
  walletId: dashboard.wallets.first.id,
  amount: 75.0,
  type: TransactionType.outflow,
  category: ExpenseCategory.food,
  merchant: 'Campus Canteen',
  note: 'Lunch',
);

// 3. Create or update a budget envelope (category: null = Overall Allowance Budget)
final budgetStatus = await backend.upsertBudget(
  name: 'Weekly Food Budget',
  category: ExpenseCategory.food,
  limitAmount: 1000.0,
  period: BudgetPeriod.weekly,
  warningThresholdPercent: 80.0,
  criticalThresholdPercent: 100.0,
);

// 4. Resolve a transaction flagged with `tx.needsReview == true`
await backend.updateTransaction(
  transactionId: tx.id,
  merchant: 'Corrected Merchant Name',
  category: ExpenseCategory.education,
  needsReview: false,
);
```

### Wiring the Built-In SMS Testing Drawer (SIM-Free Demo)

```dart
// Load curated GCash, Maya, GrabPay, BDO, BPI, UnionBank & OTP sample SMS payloads
final templates = await backend.getSampleSmsTemplates();

// Inject any template (or custom text) through the real Kotlin parsing, encryption & DB pipeline
final ingestion = await backend.simulateSms(
  sender: templates.first.sender,
  body: templates.first.body,
);
// Inspect ingestion.accepted, ingestion.totalLatencyMs, ingestion.transaction, ingestion.triggeredAlerts
```

---

## 3. Platform Channel Contract Reference

- **MethodChannel:** `com.group6.spendsense/backend`
- **EventChannel:** `com.group6.spendsense/events`

| Method Name | Arguments | Returns |
|---|---|---|
| `getDashboardSummary` | `period?: DAILY \| WEEKLY \| MONTHLY` | `DashboardSummaryModel` |
| `getDiagnostics` | — | `BackendDiagnosticsModel` (encryption, hardware backing, latency metrics) |
| `getCategories` | — | `List<{code, displayName}>` |
| `checkPermissions` | — | `PermissionStatusModel` |
| `requestSmsPermissions` | — | `PermissionStatusModel` |
| `requestNotificationPermission` | — | `PermissionStatusModel` |
| `getWallets` | — | `List<WalletModel>` (pre-seeded: Cash, GCash, Maya, GrabPay, Bank) |
| `createWallet` | `name, type, initialBalance?, providerTag?` | `WalletModel` |
| `updateWallet` | `walletId, name?, type?, balance?` | `WalletModel` |
| `updateWalletBalance` | `walletId, newBalance` | `WalletModel` |
| `deleteWallet` | `walletId` (custom wallets only) | `bool` |
| `getTransactions` | `walletId?, type?, category?, startMillis?, endMillis?, needsReview?, searchQuery?, limit?, offset?` | `List<TransactionModel>` |
| `addManualTransaction` | `walletId, amount, type, category, merchant, note?, timestamp?` | `ManualTransactionResult` |
| `updateTransaction` | `transactionId, walletId?, amount?, type?, category?, merchant?, note?, timestamp?, needsReview?` | `TransactionModel` |
| `deleteTransaction` | `transactionId` | `bool` |
| `decryptRawSms` | `transactionId` | `String?` |
| `getBudgetStatuses` | — | `List<BudgetStatusModel>` |
| `upsertBudget` | `id?, name, category?, limitAmount, period, warningThresholdPercent?, criticalThresholdPercent?, isActive?` | `BudgetStatusModel` |
| `deleteBudget` | `budgetId` | `bool` |
| `getSampleSmsTemplates` | — | `List<SampleSmsTemplateModel>` |
| `simulateSms` | `sender, body, timestamp?` | `SmsIngestionResultModel` |
| `importInboxSms` | `lookbackDays?` (default `30`), `maxMessages?` (default `500`) | `InboxImportResultModel` (offline historical SMS scan; discards personal SMS in RAM) |
| `seedBenchmarkData` | `count?` (default `500`) | `int` (inserted rows) |
| `clearFakeTransactions` | — | `int` (deleted fake/demo/benchmark rows; real SMS untouched) |
| `clearAllData` | `reseedDefaults?` (default `true`) | `bool` |

---

## 4. Verification & Evaluation Commands

Run these from the project root (`spendsense/`) to verify compilation, Dart analysis, and the 65-SMS JUnit evaluation suite:

```powershell
# 1. Run Kotlin JUnit test suite (65-SMS accuracy > 94%, latency < 50 ms, AES-256-GCM, Budget engine)
cd android
.\gradlew.bat testDebugUnitTest

# 2. Verify Dart backend client static analysis
cd ..
dart analyze lib/backend
```

> **Optional TFLite Upgrade:** When a trained quantized model is ready, place `spendsense_classifier.tflite` under `android/app/src/main/assets/`, add the TensorFlow Lite dependency in `android/app/build.gradle.kts`, and complete inference inside `TfliteExpenseClassifier.kt`. `HybridExpenseClassifier` automatically activates it while preserving the deterministic heuristic fallback.
