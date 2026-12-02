# SpendSense Backend Upgrades Design Specification

**Date:** 2026-12-02  
**Project:** SpendSense — On-Device Autonomous Student Expense Tracker (Android Native Kotlin Core + Flutter Platform Channel Bridge)  
**Scope:** Native Kotlin backend (`android/app/src/main/kotlin/com/group6/spendsense/`), Android manifest/resources/Gradle config, backward-compatible Flutter Dart backend facade (`lib/backend/`), `BACKEND_API.md`, and Kotlin JUnit tests (`android/app/src/test/`). `lib/main.dart` and Flutter UI screens remain untouched.

---

## 1. Intent & Why

SpendSense's core promise is an **offline-first, autonomous, privacy-preserving expense tracker** built for Filipino college students using Cash, GCash, Maya, GrabPay, ShopeePay, and local banks. The existing Kotlin backend already establishes SQLCipher + Android KeyStore AES-256-GCM storage, zero `INTERNET` permission in release builds, GSM SMS PDU interception, regex/heuristic extraction, and offline budget notifications.

However, a deep audit of the current codebase revealed gaps that undercut both live academic defense credibility and real-world daily reliability on Philippine Android phones:

1. **Silent privacy leaks & missing verifiable proof:** `rawSmsPreview` stores 120 characters of plaintext SMS in SQLite and sends it over the Flutter bridge alongside `rawSmsEncrypted`; transaction amounts/categories/senders are logged to Logcat; `FLAG_SECURE`, lockscreen notification redaction, biometric/PIN lock, and Android 12+ `dataExtractionRules` are missing; and `getDiagnostics()` cannot yet prove live zero-byte network I/O or live SQLCipher encryption status.
2. **Automatic spending blind spots:** `READ_SMS` is declared and requested at runtime but never used (no historical inbox backfill or missed-SMS catch-up after OEM battery killers); modern PH e-wallets and digital banks (GCash, Maya, SeaBank, GoTyme, Grab, ShopeePay, BPI) frequently deliver transaction alerts via app push notifications instead of GSM SMS; user category edits are never remembered locally; self-transfers between a user's own wallets double-count outflow and trip false budget alerts; and budget alerts spam on every subsequent purchase once over 80%/100%.
3. **Offline-first data ownership risks:** `SpendSenseDatabase` uses `fallbackToDestructiveMigration(dropAllTables = true)`, risking total data loss on schema upgrades, while `allowBackup="false"` with no user-controlled encrypted local backup/export leaves users stranded if they switch phones or want a spreadsheet.

This upgrade closes those gaps so SpendSense both **proves** its offline-first privacy claims audibly in a demo and **works reliably** as a daily driver on real Philippine Android devices.

---

## 2. Goals, Non-Goals & Anti-Goals

### Goals
- **Automatic spending capture everywhere:** Capture transactions via live GSM SMS (`SmsBroadcastReceiver`), historical/catch-up SMS Inbox Sync (`content://sms/inbox` via existing `READ_SMS`), and optional offline `NotificationListenerService` for whitelisted PH financial apps — unified through one ingestion pipeline with cross-source deduplication.
- **Smart deterministic on-device intelligence:** Learn merchant-to-category rules locally from user edits, automatically pair and exclude wallet-to-wallet self-transfers from spending/budget totals, prevent duplicate budget alert spam per period, re-evaluate budgets on transaction edits/deletes, and compute offline Safe-to-Spend & recurring expense insights.
- **Auditable, airtight offline privacy:** Eliminate plaintext raw SMS previews and sensitive Logcat output, block Android 12+ device-to-device data extraction, redact lockscreen budget notifications, provide opt-in Biometric/PIN app lock and toggleable `FLAG_SECURE`, support configurable raw SMS retention (30-day auto-shred default + instant Parse & Shred mode), and expose a live **Offline Privacy Audit** (kernel `TrafficStats` 0 B proof, StrongBox/TEE level, live SQLCipher cipher verification, manifest checks).
- **True offline data ownership:** Replace destructive migrations with explicit Room `MIGRATION_1_2`, add passphrase-encrypted portable `.spendsense` vault backup/restore (PBKDF2-HMAC-SHA256 + AES-256-GCM via Android SAF) and CSV export, and upgrade `clearAllData()` to a cryptographic panic wipe (`VACUUM` + KeyStore key rotation).
- **Backward-compatible contract:** Keep every existing MethodChannel method, EventChannel event, and Dart model call working without breaking existing Flutter code; add new capabilities additively.

### Non-Goals
- Building Flutter UI screens or modifying `lib/main.dart`.
- Adding any cloud backend, analytics SDK, crash reporter, or network sync.
- Training and bundling a `.tflite` binary model (keep `TfliteExpenseClassifier` plug-in ready without bloating APK size).
- Supporting iOS native platform channels.

### Anti-Goals (Failure Conditions)
- Adding `INTERNET` or `ACCESS_NETWORK_STATE` to `android/app/src/main/AndroidManifest.xml` (release must remain strictly zero-network at the OS permission boundary).
- Breaking screen recordings or emulators on fresh install (biometric lock and `FLAG_SECURE` must be opt-in defaults, never forced on fresh install).
- Wiping user data on schema upgrade or corrupting wallet balances during historical SMS sync or vault restore.
- Reading, storing, or logging notifications from non-financial personal apps (Messenger, WhatsApp, Instagram, etc.).

---

## 3. Constraints

- **Platform:** Android `minSdk = 26` (Android 8.0) through Android 14/15 (`targetSdk = flutter.targetSdkVersion`), Kotlin JVM 17, Room `2.8.5`, `sqlcipher-android:4.20.0`, Flutter Dart SDK `^3.14.0`.
- **Zero-Network Release Manifest:** `android/app/src/main/AndroidManifest.xml` must never declare `INTERNET` or `ACCESS_NETWORK_STATE`.
- **Minimal Offline Dependencies:** Only one new AndroidX dependency is permitted: `androidx.biometric:biometric` (for reliable API 26–35 biometric + device-credential fallback). All cryptographic primitives (`PBKDF2WithHmacSHA256`, `AES/GCM/NoPadding`, `AndroidKeyStore`) use standard Android/JCA APIs.
- **Activity Base Class:** `MainActivity` must extend `io.flutter.embedding.android.FlutterFragmentActivity` (drop-in replacement for `FlutterActivity`) because AndroidX `BiometricPrompt` requires `FragmentActivity`.
- **Single-DB Atomicity:** All persistent tables live inside `spendsense_encrypted.db` (SQLCipher AES-256).

---

## 4. Approaches Considered & Selected

### Approach A: Modular Native Core on Single SQLCipher DB v2 (Selected)
Keep one atomic SQLCipher Room database upgraded via explicit `MIGRATION_1_2` and split new functionality out of `SpendSenseRepository` into cohesive, single-responsibility packages (`telephony/`, `domain/intelligence/`, `security/`). Use `androidx.biometric:biometric` for reliable API 26–35 biometric/PIN auth and run incremental inbox catch-up + expired-SMS shredding on app resume/ingestion/explicit calls.
- **Why selected:** Preserves single-DB ACID guarantees and simple encrypted vault backup/restore, avoids WorkManager/multi-DB complexity, keeps pure Kotlin intelligence/security engines fast to unit-test on JVM, and cleanly handles API 26–35 biometrics.

### Approach B: Zero-New-Dependency Platform-API Core (Rejected)
Avoids `androidx.biometric:biometric` by using framework `BiometricPrompt` (API 28+) and `KeyguardManager`. Rejected because API 26–29 biometric/PIN credential fallback is severely fragmented on Android and fragile on student phones and emulators.

### Approach C: Multi-DB + WorkManager Background Scheduler (Rejected)
Splits encrypted raw SMS into a second SQLCipher database and adds `androidx.work:work-runtime-ktx` for periodic background inbox sync and shredding. Rejected because two SQLCipher DBs complicate migrations/backup/locking and WorkManager adds APK bloat and OEM scheduling flakiness without beating live `SmsBroadcastReceiver` + `NotificationListenerService` + app-resume catch-up.

---

## 5. Detailed Backend Architecture

### 5.1 Database Schema v2 & Explicit Migration (`data/local/`)

Bump `SpendSenseDatabase` from `version = 1` to `version = 2`, set `exportSchema = true` (or keep `exportSchema = false` with explicit SQL migration verified in tests — left to builder), and **remove** `.fallbackToDestructiveMigration(dropAllTables = true)`. Register `SpendSenseDatabase.MIGRATION_1_2`.

#### Schema Additions (`MIGRATION_1_2`)
1. **`transactions` table new columns:**
   - `sourcePackage TEXT DEFAULT NULL` — originating Android package name for push-notification captures (null for SMS/manual).
   - `transferGroupId TEXT DEFAULT NULL` — shared UUID linking an outgoing + incoming self-transfer pair across two wallets; transactions with a non-null `transferGroupId` are excluded from `periodOutflow`, `periodInflow`, `categoryBreakdown`, and budget `getOutflowInRange` calculations (while still preserving per-wallet balance accuracy!).
   - `rawSmsExpiresAt INTEGER DEFAULT NULL` — epoch millis after which `rawSmsEncrypted` is automatically nulled by the retention sweeper (`null` means never auto-expires or already shredded).
   - Add indices on `transferGroupId` and `rawSmsExpiresAt`.
   - Null out any existing `rawSmsPreview` values in `MIGRATION_1_2` (`UPDATE transactions SET rawSmsPreview = NULL`) so upgrades immediately close the plaintext leak.
2. **`budgets` table new columns:**
   - `lastAlertedSeverity TEXT DEFAULT NULL` — last `BudgetAlertSeverity` (`WARNING` or `EXCEEDED`) for which an OS notification was fired.
   - `lastAlertedPeriodStart INTEGER DEFAULT NULL` — `periodStartMillis` of the window when that alert fired.
3. **`wallets` table new column:**
   - `lastBalanceSyncMillis INTEGER NOT NULL DEFAULT 0` — timestamp of the latest **authoritative** balance snapshot (set only when an SMS/notification supplies `remainingBalance` matching `wallet.providerTag`, or when the user manually sets a wallet balance via `updateWalletBalance` / `updateWallet(balance=...)`). Prevents stale historical messages from mutating balances already captured in a newer authoritative snapshot.
4. **New table `merchant_rules` (`MerchantRuleEntity` + `MerchantRuleDao`):**
   - `id INTEGER PRIMARY KEY AUTOINCREMENT`
   - `normalizedMerchant TEXT NOT NULL UNIQUE` — normalized merchant key matching `HeuristicExpenseClassifier` normalization.
   - `displayMerchant TEXT NOT NULL` — human-readable merchant label.
   - `category TEXT NOT NULL` — learned `ExpenseCategory`.
   - `matchCount INTEGER NOT NULL DEFAULT 1` — number of times applied or confirmed.
   - `updatedAt INTEGER NOT NULL`

#### Enum Additions (`domain/model/Enums.kt`)
- `TransactionSource`: add `SMS_INBOX_SYNC`, `NOTIFICATION_AUTO`, `NOTIFICATION_SIMULATED` (keeping `SMS_AUTO`, `SMS_SIMULATED`, `MANUAL` intact).
- New `RawSmsRetentionPolicy`: `PARSE_AND_SHRED` (0 days, never persisted), `SHRED_7_DAYS`, `SHRED_30_DAYS` (default), `KEEP_ENCRYPTED`.
- New `KeyStoreSecurityLevel`: `STRONGBOX`, `TEE`, `SOFTWARE`, `UNKNOWN`.

---

### 5.2 Pillar 1: Multi-Channel Automatic Spending Capture (`telephony/`)

#### 1. `SmsSenderRegistry` Upgrades
- Fix `SHOPEEPAY` `defaultWalletTag` from `"GCASH"` to `"SHOPEEPAY"` (if no dedicated ShopeePay wallet exists, `resolveWalletForProvider` falls back to any e-wallet or first wallet, or auto-routes cleanly; builder ensures ShopeePay does not silently corrupt GCash's balance when GCash is present — add ShopeePay as a recognized tag with fallback to a generic or dedicated wallet creation / `"EWALLET"` fallback rule: specifically, check exact `providerTag` -> `defaultWalletTag` -> if `SHOPEEPAY` and no `SHOPEEPAY` wallet exists, auto-create a `"ShopeePay"` `EWALLET` wallet or route cleanly; **decision: auto-create wallet on first unrecognized dedicated e-wallet provider like `SHOPEEPAY` only if absent, or seed/fallback cleanly** — to avoid altering the 5 pre-seeded default wallets expected by tests, `resolveWalletForProvider` looks up exact `providerTag` first, then `defaultWalletTag`, and for `SHOPEEPAY` creates a non-default `"ShopeePay"` wallet on demand if one doesn't exist so it never pollutes `GCASH`!).
- Add a strict **PH Financial App Package Allowlist** mapping Android package names to `RecognizedSender`:
  - `com.globe.gcash.android` → `GCASH`
  - `com.paymaya` → `MAYA`
  - `com.grabtaxi.passenger` → `GRABPAY`
  - `com.shopee.ph` → `SHOPEEPAY`
  - `ph.com.bdo.retail` / `com.bdo.retail` → `BDO`
  - `com.bpi.ng.app` / `com.bpi.ng.mobilebanking` → `BPI`
  - `com.unionbankph.online` → `UNIONBANK`
  - `ph.com.metrobank.mcc.mbonline` → `METROBANK`
  - `com.gotyme.bank` / `com.gotyme.ph` → `GOTYME`
  - `ph.seabank.seabank` / `com.seabank.ph` → `SEABANK`
  - `com.rcbc.pulz` → `RCBC`
  - `com.securitybank.bb` → `SECURITYBANK`
  - `com.landbank.mobilebanking` → `LANDBANK`
- Allow user toggling of enabled notification packages via `PrivacySettingsStore` (all allowlisted financial packages enabled by default once OS Notification Access is granted).

#### 2. `SmsInboxSyncManager.kt` (Uses Already-Declared `READ_SMS`)
- Queries `Telephony.Sms.Inbox.CONTENT_URI` (`content://sms/inbox`) sorted chronologically (`date ASC`) so balances reconcile in real time order.
- Two modes:
  - **Incremental Catch-Up (`syncMissedSms`)**: runs automatically on app launch/resume when `READ_SMS` is granted **and `lastInboxSyncTimestamp > 0`**, scanning messages with `date > lastInboxSyncTimestamp - 60_000L` (1-minute overlap cushion; deduplication catches overlaps). On fresh install (when `lastInboxSyncTimestamp == 0`) or immediately after `clearAllData()`, the watermark initializes to `System.currentTimeMillis()` rather than backfilling automatically — ensuring clean demo resets never get flooded by real inbox SMS on resume, while still catching every missed SMS going forward.
  - **Historical Backfill (`syncSmsInbox(lookbackDays = 30)`)**: explicit on-demand scan of the last `lookbackDays` (clamped `1..365`) for onboarding auto-population; updates `lastInboxSyncTimestamp` to the latest scanned message timestamp (or `now`).
- Runs strictly on `Dispatchers.IO`, never blocks UI, enforces a per-run safety cap (e.g., 1,000 raw inbox rows), suppresses noisy per-row budget push notifications during bulk backfill (evaluating budgets once at the end of a bulk sync instead of firing 15 notifications at once!), and returns a structured `SmsSyncReport` (`scannedCount`, `ingestedCount`, `duplicateCount`, `ignoredCount`, `durationMs`, `lastSyncedTimestamp`).

#### 3. `FinancialNotificationListenerService.kt` (Offline Push Capture)
- Subclasses `android.service.notification.NotificationListenerService`, declared in `AndroidManifest.xml` with `android.permission.BIND_NOTIFICATION_LISTENER_SERVICE`.
- **Strict Privacy Gate (First Line of `onNotificationPosted`):** Immediately checks `SmsSenderRegistry.resolvePackage(sbn.packageName)` AND `PrivacySettingsStore.isNotificationCaptureEnabled()`. If the package is not an allowlisted PH financial app (e.g., Messenger, Instagram, SMS app, Gmail), returns immediately in microseconds without reading notification text, logging, or allocating parsers.
- Extracts `EXTRA_TITLE` + `EXTRA_BIG_TEXT` (falling back to `EXTRA_TEXT`), ignores ongoing/group-summary notifications, and routes into `SmsIngestionPipeline.processIncomingNotification(...)` using the exact same `SmsRegexParser` + `HybridExpenseClassifier` + repository persistence.
- **Cross-Source Deduplication:** Extend `TransactionDao` deduplication so that if BOTH an SMS and an App Push Notification arrive for the same purchase (even if one lacks a `referenceId` or has slightly different wording):
  1. Match by `(referenceId, amount)` across all sources.
  2. Fallback match by `(walletId, type, amount)` within a ±3-minute (`180_000L` ms) window when one is SMS and the other is Notification (or same sender within 10s as before).
- **Notification Simulator Hook:** Expose `simulateNotification(packageName, title, body, timestamp?)` over MethodChannel so demos can test GCash/Maya/SeaBank/GoTyme push-notification capture SIM-free.
- **Safe Balance Reconciliation Guard:** In `SpendSenseRepository`, `wallets.lastBalanceSyncMillis` advances **only** on authoritative balance snapshots (`parsed.remainingBalance != null` matching `targetWallet.providerTag`, or explicit manual `updateWalletBalance` / `updateWallet(balance=...)`). When persisting any SMS or notification transaction:
  1. If `parsed.timestamp < targetWallet.lastBalanceSyncMillis`: **skip all balance mutation** (insert transaction history only, since a newer authoritative balance snapshot already accounts for it).
  2. If `parsed.timestamp >= targetWallet.lastBalanceSyncMillis` and `parsed.remainingBalance != null` and `targetWallet.providerTag.equals(parsed.normalizedProvider, ignoreCase = true)`: set `balance = parsed.remainingBalance` and update `lastBalanceSyncMillis = parsed.timestamp`.
  3. Otherwise (`parsed.timestamp >= targetWallet.lastBalanceSyncMillis` without an authoritative balance snapshot): apply the atomic signed `delta` without advancing `lastBalanceSyncMillis`.

---

### 5.3 Pillar 2: On-Device Intelligence & Automation (`domain/intelligence/`)

#### 1. `MerchantRuleEngine.kt` (Local On-Device Learning)
- Runs **before** heuristic/TFLite fallback inside `SmsRegexParser` / `HybridExpenseClassifier` (via a `MerchantRuleLookup` callback or injected provider):
  - Normalizes `merchant` identically to `HeuristicExpenseClassifier`.
  - If a local learned rule exists in `merchant_rules`, returns that `ExpenseCategory` with confidence `0.97` and engine label `"On-Device Learned Rule"`.
- **Automatic Learning Trigger:** Whenever `updateTransaction()` changes a transaction's `category` (or resolves `needsReview = false` on a transaction with a valid merchant), `SpendSenseRepository` upserts the normalized merchant → category mapping into `merchant_rules` (optional flag `rememberCategoryRule: Boolean = true`).
- Expose `getMerchantRules()` and `deleteMerchantRule(ruleId)` so the UI can show and manage what SpendSense has learned locally.

#### 2. `SelfTransferMatcher.kt` (Wallet-to-Wallet Transfer Linking)
- Triggered automatically whenever an `SMS_AUTO`, `SMS_INBOX_SYNC`, `NOTIFICATION_AUTO`, or simulated transaction is persisted (or via explicit link/unlink):
  - Searches `TransactionDao` for an unlinked opposite-direction (`OUTFLOW` ↔ `INFLOW`) transaction on a **different** `walletId`, with exact same `amount` (or within ±₱15 InstaPay/cash-in fee tolerance when either side carries transfer keywords like `"instapay"`, `"cash in"`, `"transfer"`, `"gcash"`, `"maya"` — exact match required if no transfer keywords), within a **±10-minute** window.
  - When matched, assigns the same UUID `transferGroupId` to both rows and sets both categories to `ExpenseCategory.TRANSFER` (preserving original wallet balance deltas on each wallet!).
- **Dashboard & Budget Integrity:** All spending queries (`getOutflowInRange`, `getTotalByTypeInRange`, `getCategoryBreakdownInRange`) add `AND transferGroupId IS NULL` so moving ₱1,000 from BPI to GCash never inflates student spending or trips budget alerts.
- **Recovery & Manual Override:** Expose `linkSelfTransfer(outflowTransactionId, inflowTransactionId)` and `unlinkSelfTransfer(transactionId)` on the MethodChannel and Dart client. If either transaction in a linked pair is deleted — OR edited via `updateTransaction()` in a way that changes `amount`, `type`, `walletId`, or moves `category` away from `TRANSFER` — automatically clear `transferGroupId` on both rows and re-evaluate affected budgets.

#### 3. Budget Alert Cooldown & Edit/Delete Re-Evaluation
- In `SpendSenseRepository.evaluateAndNotifyBudgets()`:
  - Check `budget.lastAlertedPeriodStart == status.periodStartMillis` and `budget.lastAlertedSeverity`:
    - Only post an OS notification and emit `BudgetAlertTriggered` when severity **escalates** within the same period (`null/OK → WARNING`, `null/OK → EXCEEDED`, or `WARNING → EXCEEDED`), or when a brand-new period window starts!
    - Persist updated `lastAlertedSeverity` and `lastAlertedPeriodStart` to `BudgetEntity`.
    - If a user edits/deletes a transaction and spending drops below threshold, reset `lastAlertedSeverity` accordingly so future threshold crossings alert accurately.
- Call budget re-evaluation after `updateTransaction()` (if amount, type, category, or timestamp changed) and `deleteTransaction()`.

#### 4. `SpendingInsightsEngine.kt` (Offline Financial Intelligence)
Pure Kotlin engine computing zero-cloud insights from local SQLCipher data, returned via `getSpendingInsights(period?)`:
- **Daily Safe-to-Spend:** For each active budget (and overall allowance budget if present), computes `remainingAmount / daysRemainingInPeriod` (minimum 1 day), current daily burn rate (`spentAmount / daysElapsed`), projected end-of-period spend, and `onTrack: Boolean`.
- **Top Spending Drivers:** Top 3 merchants by outflow in the selected period.
- **Recurring Expense Detector:** Scans the last 90 days of non-transfer outflows, groups by normalized merchant + similar amount (±5%), and flags merchants occurring ≥ 2 times with a consistent cadence (~7d weekly, ~14d biweekly, or ~28–31d monthly) along with `estimatedNextDateMillis` and `averageAmount`.

---

### 5.4 Pillar 3: Privacy, Security Hardening & Verifiable Offline Proof (`security/`)

#### 1. Closing Silent Leaks
- **Remove plaintext `rawSmsPreview`:** Stop storing `rawSmsPreview` on new transactions (always `null`), scrub existing rows in `MIGRATION_1_2`, and return `null` for `rawSmsPreview` in `PayloadSerializer` (field kept nullable for Dart backward compatibility). Full raw SMS is only ever accessible via explicit `decryptRawSms(transactionId)`.
- **Sanitize Logcat output:** Replace financial details (`amount`, `category`, `provider`, `senderId`) in `SmsIngestionPipeline` and `SmsBroadcastReceiver` logs with redacted operational metrics (e.g., `"Pipeline ingested tx in X.XX ms"` — zero PII/amounts/senders in Logcat).
- **Android 12+ `dataExtractionRules`:** Add `android/app/src/main/res/xml/data_extraction_rules.xml` and `backup_rules.xml` excluding all databases, SharedPreferences, and files from both `<cloud-backup>` and `<device-transfer>`, and wire `android:dataExtractionRules="@xml/data_extraction_rules"` + `android:fullBackupContent="@xml/backup_rules"` in `AndroidManifest.xml`.
- **Lockscreen-redacted budget notifications:** In `BudgetNotificationHelper`, set `.setVisibility(NotificationCompat.VISIBILITY_PRIVATE)` and attach `.setPublicVersion(...)` containing a redacted message (`"SpendSense Budget Alert — Open app to view details"`) with zero peso amounts or category names exposed on a locked screen.
- **Passphrase memory hygiene:** Configure SQLCipher's `SupportOpenHelperFactory` with passphrase clearing enabled (`clearPassphrase = true` if supported by `sqlcipher-android:4.20.0`, or wipe local copies immediately after `SupportOpenHelperFactory` copies the key — verified at compile/test time).

#### 2. `PrivacySettingsStore.kt` (Private App Preferences)
Stores user-configurable privacy preferences locally with demo-friendly secure defaults:
- `rawSmsRetentionPolicy`: default `SHRED_30_DAYS` (options: `PARSE_AND_SHRED`, `SHRED_7_DAYS`, `SHRED_30_DAYS`, `KEEP_ENCRYPTED`).
- `biometricLockEnabled`: default `false`.
- `requireAuthForRawSms`: default `false` (can require biometric/PIN before `decryptRawSms`).
- `screenSecurityEnabled` (`FLAG_SECURE`): default `false` (toggles `WindowManager.LayoutParams.FLAG_SECURE` live on `MainActivity.window`).
- `notificationCaptureEnabled`: default `true` (effective only when user grants Android Notification Listener access).
- `enabledNotificationPackages`: default all allowlisted PH financial packages.

#### 3. Raw SMS Retention & Auto-Shred Sweeper
- When `rawSmsRetentionPolicy == PARSE_AND_SHRED`, `rawSmsEncrypted` is **never written** to SQLite (stays `null`, `rawSmsExpiresAt = null`) — only the extracted structured transaction is stored.
- For `SHRED_7_DAYS` / `SHRED_30_DAYS`, `rawSmsExpiresAt` is set to `now + retentionMillis`.
- `purgeExpiredRawSms()` runs automatically on backend startup/resume and when changing policy; switching to `PARSE_AND_SHRED` can optionally shred all existing stored `rawSmsEncrypted` blobs immediately (`shredAllRawSmsNow()`).

#### 4. `OfflinePrivacyAuditor.kt` (Live Verifiable Offline Proof)
Upgrades `BackendDiagnostics` (keeping all existing keys intact and adding new auditable fields):
- `networkTxBytes: Long` & `networkRxBytes: Long` — live kernel stats from `android.net.TrafficStats.getUidTxBytes(Process.myUid())` / `getUidRxBytes(...)` (returns `0` in release builds!).
- `isDebugBuild: Boolean` — clearly distinguishes debug Hot-Reload `INTERNET` permission from release zero-network enforcement, alongside `releaseManifestZeroNetwork: Boolean` and `zeroNetworkPermissionEnforced: Boolean`.
- `keyStoreSecurityLevel: String` (`STRONGBOX` | `TEE` | `SOFTWARE` | `UNKNOWN`).
- `sqlCipherVersion: String` — live query of `PRAGMA cipher_version` from the open encrypted database.
- `sqlCipherIntegrityOk: Boolean` — live verification that SQLCipher is actively encrypting the database file (checks database file header does **not** start with plaintext `"SQLite format 3\u0000"`!). That's a killer, undeniable proof that the file on disk is ciphertext!
- `backupDisabledEnforced: Boolean` — verifies `ApplicationInfo.FLAG_ALLOW_BACKUP == 0`.
- `flagSecureActive: Boolean` — current `FLAG_SECURE` window state.
- `biometricLockEnabled: Boolean`, `rawSmsRetentionPolicy: String`, `encryptedRawSmsCount: Int`, `databaseSizeBytes: Long`, `notificationListenerEnabled: Boolean`, `lastInboxSyncMillis: Long`, `learnedMerchantRuleCount: Int`.

#### 5. `BiometricAuthManager.kt` + `FLAG_SECURE` (`MainActivity.kt`)
- `MainActivity` extends `FlutterFragmentActivity`.
- Applies/clears `WindowManager.LayoutParams.FLAG_SECURE` on `onCreate` and whenever `updatePrivacySettings(screenSecurityEnabled = ...)` is called.
- Uses `androidx.biometric.BiometricManager` + `BiometricPrompt` with `BIOMETRIC_STRONG or BIOMETRIC_WEAK or DEVICE_CREDENTIAL` so fingerprint, face unlock, or device PIN/pattern all work seamlessly across real phones and emulators (API 26–35).
- **Enforcement Boundary (Builder Call):**
  - `requireAuthForRawSms`: enforced **natively** at the Platform Channel boundary — when enabled, `FlutterBridgeHandler` intercepts `decryptRawSms(transactionId)`, prompts via `MainActivity`'s `BiometricAuthManager`, and returns `ERR_AUTH_REQUIRED` if cancelled/failed (never decrypting raw SMS without native verification).
  - `biometricLockEnabled`: stored natively in `PrivacySettingsStore` and exposed via `getPrivacySettings()` / `getDiagnostics()`, while the Flutter UI owns the app-lock screen flow by calling `authenticateUser()` on launch/resume. This prevents double-prompting, avoids blocking background `SmsBroadcastReceiver` / `NotificationListenerService` ingestion, and keeps Flutter navigation clean.
- Exposes `checkBiometricAvailability()` and `authenticateUser(reason)` via MethodChannel.

---

### 5.5 Pillar 4: Offline-First Data Ownership & Resilience (`security/`)

#### 1. `EncryptedVaultBackupManager.kt` (Portable `.spendsense` Vault + CSV Export via Android SAF)
- **Zero-Storage-Permission SAF Flow:** Uses Android's `Intent.ACTION_CREATE_DOCUMENT` (export) and `Intent.ACTION_OPEN_DOCUMENT` (import) via `MainActivity` activity result callbacks — requires **zero** `READ/WRITE_EXTERNAL_STORAGE` permissions and works across Android 8–15!
- **`.spendsense` Encrypted Vault Format (v1):**
  - Serializes the full structured ledger (`wallets`, `transactions` **excluding raw SMS payloads**, `budgets`, `merchantRules`, schema metadata) to canonical JSON (`org.json.JSONObject` — built into Android, zero extra dependency). Raw SMS blobs remain strictly device-local inside each phone's hardware Android KeyStore boundary and are never exported; restored transactions have `rawSmsEncrypted = null` and `rawSmsExpiresAt = null`.
  - Derives a 256-bit AES key from the user's chosen passphrase (minimum 8 chars) using **`PBKDF2WithHmacSHA256` (210,000 iterations, random 16-byte salt)**.
  - Encrypts JSON bytes with **AES-256-GCM (12-byte random IV, 128-bit auth tag)**.
  - Binary envelope: `[Magic "SSV1" (4B)] [Version (1B)] [Iterations (4B)] [Salt (16B)] [IV (12B)] [Ciphertext + GCM Tag]` (or base64-encoded JSON envelope with explicit `format`, `kdf`, `iterations`, `salt`, `iv`, `ciphertext` — JSON envelope is self-describing and resilient; **use structured JSON envelope `application/octet-stream` `.spendsense`**).
  - Pure crypto core is decoupled from Android `Uri`/`ContentResolver` so it is 100% unit-testable on JVM (wrong passphrase throws `AEADBadTagException`, tampered ciphertext fails auth tag verification!).
- **Vault Restore (`importEncryptedVault`):**
  - Decrypts and validates schema + integrity **in memory first** before touching SQLite.
  - Performs an **atomic full-replace** inside a single `database.withTransaction { ... }` block (clears existing rows, restores wallets with original IDs, transactions, budgets, and merchant rules, resets `lastBalanceSyncMillis`), emitting `BackendEvent.DataCleared` + refreshed summary. If decryption or validation fails, the existing local database is completely untouched!
- **CSV Export (`exportTransactionsCsv`):**
  - Writes RFC-4180-escaped CSV (`Date,Type,Wallet,Merchant,Category,Amount,Currency,ReferenceID,Source,TransferLinked,Note`) via SAF `ACTION_CREATE_DOCUMENT` (`text/csv`), supporting optional date range filters. Never includes raw SMS bodies.

#### 2. Cryptographic Panic Wipe (`clearAllData` Upgrade)
- Adds optional `cryptographicWipe: Boolean = false` parameter to `clearAllData(reseedDefaults, cryptographicWipe)`:
  - Always deletes all rows inside a transaction (and deletes `merchant_rules`).
  - Runs `VACUUM` on SQLCipher to physically purge freed B-tree pages from the `.db` file.
  - When `cryptographicWipe = true`, also clears `PrivacySettingsStore` sync metadata, generates a fresh 256-bit SQLCipher passphrase via `DatabasePassphraseProvider.rotatePassphrase()`, executes SQLCipher `PRAGMA rekey` (using hex-encoded raw key), and rotates the Android KeyStore master key — making any prior forensic copy of the old wrapped key useless.

---

### 5.6 Pillar 5: Platform Channel Contract, Dart Client & Testing

All existing methods in `ChannelContract` and `SpendSensePlatformService` remain 100% intact. Additive methods:

| Method Name | Arguments | Returns |
|---|---|---|
| `syncSmsInbox` | `lookbackDays?: Int` (null = incremental catch-up) | `SmsSyncReportModel` |
| `openNotificationListenerSettings` | — | `bool` |
| `simulateNotification` | `packageName, title, body, timestamp?` | `SmsIngestionResultModel` |
| `getSpendingInsights` | `period?: DAILY \| WEEKLY \| MONTHLY` | `SpendingInsightsModel` |
| `getMerchantRules` | — | `List<MerchantRuleModel>` |
| `deleteMerchantRule` | `ruleId: Int` | `bool` |
| `linkSelfTransfer` | `outflowTransactionId: Int, inflowTransactionId: Int` | `String` (`transferGroupId`) |
| `unlinkSelfTransfer` | `transactionId: Int` | `bool` |
| `getPrivacySettings` | — | `PrivacySettingsModel` |
| `updatePrivacySettings` | `rawSmsRetentionPolicy?, biometricLockEnabled?, requireAuthForRawSms?, screenSecurityEnabled?, notificationCaptureEnabled?, enabledNotificationPackages?` | `PrivacySettingsModel` |
| `shredAllRawSms` | — | `Int` (count shredded) |
| `checkBiometricAvailability` | — | `BiometricStatusModel` |
| `authenticateUser` | `reason?: String` | `BiometricAuthResultModel` |
| `exportEncryptedVault` | `passphrase: String` | `VaultExportResultModel` (opens SAF picker) |
| `importEncryptedVault` | `passphrase: String` | `VaultImportResultModel` (opens SAF picker) |
| `exportTransactionsCsv` | `startMillis?, endMillis?` | `CsvExportResultModel` (opens SAF picker) |

Additive existing-method parameters / return fields:
- `checkPermissions` adds `notificationListenerGranted: bool`.
- `updateTransaction` adds optional `rememberCategoryRule: bool = true`.
- `clearAllData` adds optional `cryptographicWipe: bool = false`.
- `getDiagnostics` adds the live Privacy Audit fields (`networkTxBytes`, `networkRxBytes`, `isDebugBuild`, `keyStoreSecurityLevel`, `sqlCipherVersion`, `sqlCipherIntegrityOk`, `backupDisabledEnforced`, `flagSecureActive`, `biometricLockEnabled`, `rawSmsRetentionPolicy`, `encryptedRawSmsCount`, `databaseSizeBytes`, `notificationListenerEnabled`, `lastInboxSyncMillis`, `learnedMerchantRuleCount`).
- `TransactionModel` adds `sourcePackage`, `transferGroupId`, `isTransferLinked` (computed), and keeps `rawSmsPreview` nullable (always `null` going forward).
- `EventChannel` adds `INBOX_SYNC_COMPLETED`, `PRIVACY_SETTINGS_UPDATED`, `VAULT_RESTORED` events (existing Dart `UnknownBackendEvent` fallback + new typed event subclasses keep consumers safe).

#### Verification & Unit Tests (`android/app/src/test/`)
Expand Kotlin JUnit tests alongside the existing 4 test suites:
- `MerchantRuleAndTransferTest.kt` — merchant normalization, learned rule override priority, self-transfer pair matching & fee tolerance, exclusion from totals.
- `SpendingInsightsEngineTest.kt` — daily Safe-to-Spend math, burn-rate projections, weekly/monthly recurring expense cadence detection.
- `EncryptedVaultCryptoTest.kt` — PBKDF2 + AES-256-GCM round-trip, wrong passphrase rejection (`AEADBadTagException`), ciphertext tamper rejection, CSV RFC-4180 escaping.
- `NotificationAndDeduplicationTest.kt` — PH app package allowlist enforcement (non-financial packages rejected), push notification parsing across GCash/Maya/SeaBank/GoTyme/BPI, cross-source SMS + push deduplication.
- `BudgetPeriodAndAlertTest.kt` — expanded with per-period alert cooldown & escalation tests (`OK -> WARNING -> WARNING(suppressed) -> EXCEEDED -> new period`).
- Verify with `.\gradlew.bat testDebugUnitTest` and `dart analyze lib/backend`.

---

## 6. Decisions Made vs. Left to Builder

- **Decided by user:**
  - Dual focus on live demo proof + real PH Android phone reliability.
  - Capture channels: Live GSM SMS + `READ_SMS` inbox sync/catch-up + optional `NotificationListenerService` with cross-source deduplication.
  - Intelligence: Smart Deterministic Suite (local merchant learning, self-transfer linking, budget cooldowns, Safe-to-Spend + recurring analytics; TFLite stays plug-in ready).
  - Privacy: Full Privacy Suite with demo-friendly secure defaults (plaintext preview removed, 30-day auto-shred default + Parse & Shred option, opt-in Biometric/PIN lock and toggleable `FLAG_SECURE`, Live Offline Privacy Audit).
  - Ownership: Explicit Room migrations, passphrase-encrypted `.spendsense` vault backup/restore (atomic replace) + CSV export via SAF, cryptographic panic wipe.
  - Delivery scope: Native Kotlin backend + `lib/backend/` Dart client + `BACKEND_API.md` + tests (`lib/main.dart` untouched).
  - Architecture: Approach A (Modular Native Core on Single SQLCipher DB v2 + `androidx.biometric:biometric`).
- **Calls made after builder review (easy to override before planning):**
  - **Auth enforcement split:** `requireAuthForRawSms` is enforced natively inside `FlutterBridgeHandler` before `decryptRawSms` runs (returns `ERR_AUTH_REQUIRED` on cancel/failure), while `biometricLockEnabled` is persisted natively and enforced by the Flutter lock overlay calling `authenticateUser()` so background SMS/notification capture is never blocked and startup doesn't double-prompt.
  - **Historical balance guard:** `wallets.lastBalanceSyncMillis` advances only on authoritative snapshots (`remainingBalance` matching wallet `providerTag` or manual `updateWalletBalance`); any older message (`timestamp < lastBalanceSyncMillis`) inserts into history without mutating the current balance, preventing double-counting.
  - **On-resume catch-up watermark:** Automatic on-resume `syncMissedSms` only scans after `lastInboxSyncTimestamp > 0`; fresh installs and `clearAllData()` initialize the watermark to `now`, so explicit `syncSmsInbox(lookbackDays)` controls historical backfill and demo wipes never unexpectedly re-import old SMS.
  - **Raw SMS excluded from `.spendsense` vault backups:** Portable encrypted backups contain structured ledger data only (`wallets`, `transactions`, `budgets`, `merchantRules`); raw SMS blobs stay strictly bound to the originating phone's hardware KeyStore.
  - **Self-transfer recovery:** Added `linkSelfTransfer` / `unlinkSelfTransfer` RPCs and automatic unlinking if a linked transaction's `amount`, `type`, `walletId`, or `category` (away from `TRANSFER`) is edited.
- **Left to builder:**
  - Exact `sqlcipher-android:4.20.0` `SupportOpenHelperFactory` constructor overload for passphrase clearing and `PRAGMA rekey` syntax verification against the bundled SQLCipher library.
  - Exact `androidx.biometric:biometric` stable version compatible with `compileSdk` / AGP in `android/app/build.gradle.kts`.
  - Exact SAF request codes, helper method decomposition, and sample notification templates in `SampleSmsBank`.
