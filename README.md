# SpendSense — On-Device Autonomous Student Expense Tracker

> **CS 312: Mobile Computing (CS 3103) — Group 6**  
> Batangas State University – The National Engineering University (Alangilan Campus)

**SpendSense** is an **offline-first Android personal finance tracker** built for college students managing daily allowances across Cash, e-wallets (**GCash**, **Maya**, **GrabPay**, **ShopeePay**), and Philippine commercial/digital banks (**BDO**, **BPI**, **UnionBank**, **Metrobank**, **LandBank**, **GoTyme**, **SeaBank**, **RCBC**, **Security Bank**, **PNB**, **Chinabank**).

It combines a **native Kotlin mobile-computing core** (GSM SMS interception, regex extraction, on-device categorization, and hardware-backed AES-256 encrypted persistence) with a **Flutter (Dart) Emerald Glass UI** connected via Android Platform Channels (`MethodChannel` & `EventChannel`).

---

## Team Composition

| Member | Role |
|---|---|
| **Celestial, Ritzy Leewis G.** | Team Lead, Native Kotlin & Mobile Computing Systems Dev |
| **Guillo, Rejc C.** | Flutter UI/UX Dev, QA & Evaluation Lead |

---

## System Architecture

```text
GSM Cellular Network / SMSC (GSM 03.40 SMS PDU)
        │
        ▼
Android Telephony Subsystem (SMS_RECEIVED)
        │
        ├──► SmsBroadcastReceiver (Kotlin, goAsync + Dispatchers.IO, multi-part PDU reassembly)
        ├──► SmsInboxScanner      (User-initiated 30-day local inbox import, discards personal SMS in RAM)
        └──► Built-in SMS Simulator (SIM-free live demo & testing drawer)
                │
                ▼
        SmsIngestionPipeline
          ├── SmsSenderRegistry (Authenticates e-wallet/bank sender IDs & short codes)
          ├── SmsRegexParser    (Currency-anchored extraction, OTP/promo filter, needsReview flag)
          └── HybridExpenseClassifier (On-device Filipino student lexicon; TFLite-ready hook)
                │
                ▼
        SpendSenseRepository (Encryption Bridge)
          ├── Room + SQLCipher AES-256 Database (Passphrase wrapped by Android KeyStore AES-256-GCM)
          ├── Multi-Wallet Atomic Balance Sync (Cash, GCash, Maya, GrabPay, Bank + custom)
          ├── BudgetAlertEngine + BudgetNotificationHelper (Offline OS alerts at 80% / 100%)
          └── SharedFlow<BackendEvent>
                │
                ▼
        SpendSenseViewModel (MVVM Core)
                │
                ▼
        FlutterBridgeHandler (MethodChannel + EventChannel)
                │
                ▼
        lib/backend/ (Typed Dart Client) ──► lib/frontend/ (Emerald Glass Flutter UI)
```

---

## Key Features Implemented

### 1. Native Kotlin Backend (`android/app/src/main/kotlin/com/group6/spendsense/`)
- **Autonomous GSM SMS Interception (`SmsBroadcastReceiver.kt`):** Captures `android.provider.Telephony.SMS_RECEIVED` broadcasts (protected by `android.permission.BROADCAST_SMS`), reassembles multi-part 160-character GSM PDUs, extracts dual-SIM subscription IDs, and records `System.nanoTime()` on `onReceive()` entry for latency profiling—working even when the Flutter UI is closed.
- **Historical Inbox Import (`SmsInboxScanner.kt`):** User-initiated 30-day scan of `Telephony.Sms.Inbox.CONTENT_URI` processed chronologically (`DATE ASC`) with idempotent deduplication. Non-financial/personal SMS are discarded immediately in RAM and never saved or logged.
- **Resilient Regex Parser (`SmsRegexParser.kt` & `SmsSenderRegistry.kt`):** Anchors on currency tokens (`PHP`, `Php`, `₱`, `P`) and action keywords rather than brittle fixed string positions. Filters out OTPs, login alerts, promos, and standalone balance inquiries. Flags incomplete parses (`needsReview = true`) for one-tap user correction.
- **On-Device Categorizer (`HeuristicExpenseClassifier.kt`, `TfliteExpenseClassifier.kt`, `HybridExpenseClassifier.kt`):** Classifies transactions locally in `< 5 ms` across 10 student categories (`FOOD`, `TRANSPORT`, `EDUCATION`, `BILLS_UTILITIES`, `SHOPPING`, `ENTERTAINMENT`, `HEALTH`, `ALLOWANCE_INCOME`, `TRANSFER`, `OTHER`), with a plug-in seam for a quantized `.tflite` model (`assets/spendsense_classifier.tflite`).
- **Hardware-Backed Encryption (`KeyStoreManager.kt`, `DatabasePassphraseProvider.kt`, `AesGcmCrypto.kt`, `SpendSenseDatabase.kt`):** Generates a 256-bit AES-GCM master key in **Android KeyStore** (StrongBox with TEE fallback) to wrap a 256-bit CSPRNG **SQLCipher** database key. Raw SMS strings are also individually encrypted with AES-256-GCM (128-bit auth tag) before storage.
- **Budget Alert Engine (`BudgetAlertEngine.kt`, `BudgetPeriodCalculator.kt`, `BudgetNotificationHelper.kt`):** Evaluates Daily, Weekly (Mon–Sun), and Monthly overall or per-category spending limits and dispatches offline Android OS notifications + Flutter `EventChannel` events at `WARNING` (80%) and `EXCEEDED` (100%).

### 2. Flutter UI/UX (`lib/frontend/` & `lib/backend/`)
- **Emerald Glass Design System:** Deep emerald-to-forest gradient hero with bokeh orbs, `BackdropFilter` frosted glass surfaces, toggleable **Light & Dark Mode**, and a top-bar **Color Palette Studio** (`Emerald Glass`, `Lime Aura`, `Forest Ledger`, `Minty Fresh`).
- **Custom Logo & Opening Animation:** Vector `CustomPainter` **Brain Piggy Bank + Coin** logo (`SpendSenseLogo`) with a 1.7s choreographed coin-drop, rattle, and `"SpendSense"` reveal animation (`WelcomeSplashOverlay`), replayable anytime by tapping the top-left logo.
- **Swipeable, Looping Wallet Deck (`SwipeableWalletStack`):** Swipe horizontally on Home to cycle infinitely through wallets (`GCash → Maya → GrabPay → Bank → Cash → GCash`); tap the front card to set an opening balance.
- **Interactive Expenses & Budget Visualizations (`BubbleClusterChart`):** Continuously hovering frosted category bubbles (tap any bubble to inspect category spend) and animated budget progress bars.
- **Hide Balance & Rolling Tab Counters:** Explicit eye-icon toggle to mask balances (`₱ ••••••`) and slot-style random count-up number animations (`AnimatedRollingNumber`) when switching tabs.
- **Demo & Testing Tools:** Built-in **SMS Simulator**, **Import Inbox SMS (30d)**, **Load Demo Student Data**, **Clear Fake Data** (preserves real scanned SMS), and **Security & Performance Diagnostics**.

---

## Offline Privacy & Security Guarantees

| Requirement | Implementation |
|---|---|
| **Zero Network Transmission (R2)** | Release `AndroidManifest.xml` omits `INTERNET` and `ACCESS_NETWORK_STATE`, and sets `android:allowBackup="false"` and `android:usesCleartextTraffic="false"`. |
| **Data-at-Rest Encryption** | SQLCipher AES-256 database + Android KeyStore AES-256-GCM key wrapping + per-record AES-256-GCM raw SMS encryption. |
| **Android OS Support** | Targets Android 14+ (`compileSdk` / `targetSdk` via Flutter) with `minSdk = 26` (Android 8.0+). |

---

## Project Structure

```text
spendsense/
├── android/
│   └── app/src/
│       ├── main/
│       │   ├── AndroidManifest.xml
│       │   └── kotlin/com/group6/spendsense/
│       │       ├── MainActivity.kt               # Platform Channel & runtime permissions host
│       │       ├── SpendSenseBackend.kt          # Singleton service locator
│       │       ├── bridge/                       # ChannelContract, PayloadSerializer, FlutterBridgeHandler
│       │       ├── budget/                       # BudgetAlertEngine, BudgetPeriodCalculator, Notifications
│       │       ├── data/                         # Room entities, DAOs, SpendSenseDatabase, Repository
│       │       ├── domain/                       # Enums, DomainModels, On-device Classifiers
│       │       ├── security/                     # KeyStoreManager, DatabasePassphraseProvider, AesGcmCrypto
│       │       ├── telephony/                    # SmsBroadcastReceiver, SmsInboxScanner, SmsRegexParser, SampleSmsBank
│       │       └── viewmodel/                    # SpendSenseViewModel (StateFlow / SharedFlow)
│       └── test/kotlin/com/group6/spendsense/
│           ├── SmsParserAccuracyTest.kt          # 65-SMS accuracy (>94%) & latency (<50ms) suite
│           ├── ExpenseClassifierTest.kt          # Categorization accuracy & <500ms SLA
│           ├── BudgetPeriodAndAlertTest.kt       # Daily/Weekly/Monthly windows & 80%/100% thresholds
│           └── AesGcmCryptoTest.kt               # AES-256-GCM round-trip & tamper detection
├── lib/
│   ├── main.dart                                 # SpendSenseApp root entry point
│   ├── backend/                                  # Typed Dart Platform Channel client & models
│   └── frontend/                                 # Emerald Glass UI (controllers, screens, theme, widgets)
├── test/widget_test.dart                         # Theme, Logo, RollingNumber & WelcomeOverlay tests
└── BACKEND_API.md                                # Complete Kotlin ↔ Dart Platform Channel reference
```

---

## QA & Evaluation Guide (For Documentation & Final Defense)

Use this checklist to collect screenshots, profiler numbers, and test results for **Part 5A (Evaluation Metrics)** of the proposal:

| Metric | Target | How to Measure & Verify |
|---|---|---|
| **SMS Ingestion & Extraction Accuracy** | `> 94%` precision & recall | Run `.\gradlew.bat testDebugUnitTest` inside `android/`. Executes `SmsParserAccuracyTest` against **65 SMS samples** (55 PH e-wallet/bank receipts + 10 OTP/promo/personal negatives). |
| **End-to-End Processing Latency** | `< 250 ms` average across 20 trials | Open **Style Studio → Security & Diagnostics** inside the app, inject 20 sample SMS via **SMS Simulator**, and record `Last` & `Average Ingestion Latency (ms)`. |
| **Offline Data Privacy & Isolation** | `0` outbound packets (`0 KB`) | Run Android Studio **Network Profiler** on a release or debug session during SMS simulation, inbox import, and ledger navigation with Wi-Fi ON and in Airplane Mode. |
| **Cold Startup & Query Latency** | `< 800 ms` with 500 rows | Open **Security & Diagnostics → Seed 500 Benchmark Rows**, force-close the app, and profile cold launch to interactive dashboard in **Android Studio Profiler**. |

---

## Download & Install on Android (Mobile Users — APK)

- **Requirements:** Android 8.0 (API 26) or higher. Works **100% offline** with no account or login required.
- **Download APK:** [**Download Latest SpendSense Release APK**](https://github.com/richeeese/SpendSense/releases/latest) *(or check the [Releases](https://github.com/richeeese/SpendSense/releases) page for `spendsense-release.apk` / `app-release.apk`)*.

### Step-by-Step Installation
1. **Download** the `.apk` file from the link above on your Android phone.
2. **Allow installation:** Tap the downloaded `.apk` file in your browser/Files app. If prompted, tap **Settings → Allow from this source**, then tap **Install**.
   - *(If Google Play Protect asks to scan the app, tap **Install anyway** / **More details → Install anyway**.)*
3. **Grant Offline SMS & Notification Permissions (Important):**
   - Open **SpendSense**, tap the **SMS icon** (or **Palette Studio → SMS Simulator**), and tap **Grant SMS** and **Grant Alerts**.
   - **On Android 13, 14, or 15** (if SMS is grayed out / blocked as a *Restricted setting* for sideloaded APKs):
     1. Open your phone's **Settings → Apps → SpendSense**.
     2. Tap the **three dots (`⋮`)** in the top-right corner → **Allow restricted settings** (confirm with your PIN/fingerprint).
     3. Go to **Permissions → SMS → Allow** (and **Notifications → Allow**).
4. **Optional — Battery Optimization (Xiaomi / OPPO / Realme / Samsung):**  
   To ensure SpendSense captures incoming GCash/Maya/bank SMS even when closed, set **Settings → Apps → SpendSense → Battery** to **Unrestricted**.
5. **Import Existing Receipts (Optional):**  
   Inside SpendSense's **SMS Ingestion & Testing Drawer**, tap **Import Inbox SMS (30d)** to scan your last 30 days of financial SMS locally.

*(Maintainer note: Pushing a version tag such as `git tag v1.0.0 && git push origin v1.0.0` — or running **Actions → Release Android APK** on GitHub — automatically runs tests, builds the release APK, and publishes `spendsense-release.apk` to GitHub Releases.)*

---

## Setup, Build & Run Commands (Developers)

### Prerequisites
- Flutter SDK (`sdk: ^3.14.0` in `pubspec.yaml`)
- Android Studio with Android SDK (API 26+ / API 34 recommended)
- Ensure `android/local.properties` contains your local `sdk.dir` and `flutter.sdk` paths.

### 1. Run Static Analysis & Automated Tests
```powershell
# Dart static analysis & Flutter widget tests
dart analyze lib test
flutter test

# Kotlin JUnit tests (65-SMS accuracy, classifier, budget engine, AES-256-GCM)
cd android
.\gradlew.bat testDebugUnitTest
```

### 2. Run on Android Emulator (AVD) or Physical Phone
```powershell
# Debug mode (for development & Hot Reload/Restart)
flutter run

# Standalone Release APK (recommended for personal phones so Developer Options can be turned off for GCash)
flutter run --release
```

> **Note for Testing on Physical Android Phones (Android 13+):**  
> - For sideloaded/USB-installed builds, if SMS permissions are restricted, open **Settings → Apps → SpendSense → `⋮` (top-right) → Allow restricted settings → Permissions → Allow SMS & Notifications**.  
> - Financial apps like GCash block launching while **Developer Options** is enabled. After installing via `flutter run --release`, you can unplug the USB cable and turn **Developer Options** off—SpendSense will continue running standalone offline.

---

## Further Reference
- [BACKEND_API.md](BACKEND_API.md) — Full `MethodChannel` / `EventChannel` contract and Dart usage examples.
- [lib/frontend/README.md](lib/frontend/README.md) — Frontend folder structure.
- [lib/backend/README.md](lib/backend/README.md) — Backend bridge ownership notes.
