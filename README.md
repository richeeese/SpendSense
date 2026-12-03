# SpendSense

CS 312: Mobile Computing (CS 3103), Group 6  
Batangas State University - The National Engineering University (Alangilan Campus)

SpendSense is an offline Android expense tracker for college students. It tracks Cash, e-wallets (GCash, Maya, GrabPay, ShopeePay), and local banks (BDO, BPI, UnionBank, Metrobank, LandBank, GoTyme, SeaBank, RCBC, Security Bank, PNB, Chinabank).

The native Kotlin layer handles SMS interception, regex parsing, local categorization, and SQLCipher + Android KeyStore encryption. The Flutter UI connects to it through Android Platform Channels (`MethodChannel` and `EventChannel`).

## Team

| Member | Role |
|---|---|
| Celestial, Ritzy Leewis G. | Team Lead, Native Kotlin & Mobile Computing Systems Dev |
| Guillo, Rejc C. | Flutter UI/UX Dev, QA & Evaluation Lead |

## Architecture

```text
GSM Network / SMSC (SMS PDU)
        |
        v
Android Telephony (SMS_RECEIVED)
        |
        +--> SmsBroadcastReceiver (Kotlin, multi-part PDU reassembly on Dispatchers.IO)
        +--> SmsInboxScanner      (user-triggered 30-day inbox scan, ignores personal SMS)
        +--> SMS Simulator        (manual testing drawer for demos without a SIM)
                |
                v
        SmsIngestionPipeline
          |-- SmsSenderRegistry       (matches known e-wallet and bank sender IDs)
          |-- SmsRegexParser          (currency-anchored extraction, skips OTPs/promos)
          +-- HybridExpenseClassifier (keyword rules for 10 categories; TFLite hook ready)
                |
                v
        SpendSenseRepository
          |-- Room + SQLCipher AES-256 DB (key wrapped with Android KeyStore AES-256-GCM)
          |-- Multi-wallet balance updates (Cash, GCash, Maya, GrabPay, Bank + custom)
          |-- BudgetAlertEngine + BudgetNotificationHelper (local alerts at 80% / 100%)
          +-- SharedFlow<BackendEvent>
                |
                v
        SpendSenseViewModel -> FlutterBridgeHandler -> lib/backend/ -> lib/frontend/
```

## Main Features

### Native Kotlin backend (`android/app/src/main/kotlin/com/group6/spendsense/`)
- `SmsBroadcastReceiver.kt` listens for `SMS_RECEIVED`, reassembles multi-part PDUs, records dual-SIM subscription IDs, and logs processing time even when the UI is closed.
- `SmsInboxScanner.kt` scans the last 30 days of `Telephony.Sms.Inbox.CONTENT_URI` when requested by the user. Personal SMS messages are discarded in memory and never saved.
- `SmsRegexParser.kt` and `SmsSenderRegistry.kt` extract amounts, merchants, and reference IDs using currency markers (`PHP`, `Php`, `₱`, `P`). OTPs, promos, and balance inquiries are ignored, and partial matches are marked with `needsReview = true`.
- `HeuristicExpenseClassifier.kt`, `TfliteExpenseClassifier.kt`, and `HybridExpenseClassifier.kt` categorize transactions locally across 10 categories (`FOOD`, `TRANSPORT`, `EDUCATION`, `BILLS_UTILITIES`, `SHOPPING`, `ENTERTAINMENT`, `HEALTH`, `ALLOWANCE_INCOME`, `TRANSFER`, `OTHER`), with an optional `.tflite` model hook at `assets/spendsense_classifier.tflite`.
- `KeyStoreManager.kt`, `DatabasePassphraseProvider.kt`, `AesGcmCrypto.kt`, and `SpendSenseDatabase.kt` encrypt the Room database with SQLCipher AES-256 using a 256-bit key wrapped by Android KeyStore (StrongBox with TEE fallback). Raw SMS bodies are encrypted with AES-256-GCM before storage.
- `BudgetAlertEngine.kt`, `BudgetPeriodCalculator.kt`, and `BudgetNotificationHelper.kt` check Daily, Weekly (Mon-Sun), and Monthly budgets and post local Android notifications at 80% (warning) and 100% (exceeded).

### Flutter frontend (`lib/frontend/` and `lib/backend/`)
- Custom Emerald Glass theme with Light/Dark mode and 4 color palettes (Emerald Glass, Lime Aura, Forest Ledger, Minty Fresh).
- Vector brain piggy bank logo (`SpendSenseLogo`) with a short startup animation (`WelcomeSplashOverlay`) that replays when you tap the top-left logo.
- Swipeable wallet card stack (`SwipeableWalletStack`) cycling through GCash, Maya, GrabPay, Bank, and Cash, with tap-to-edit opening balance.
- Expenses screen with floating category bubbles (`BubbleClusterChart`), period filters (Today, This Week, This Month, All Time), and budget progress bars.
- Balance masking toggle, manual transaction logging with insufficient-balance checks, SMS Simulator, 30-day Inbox Import, Demo Data loader, and Diagnostics view.

## Offline Privacy & Security

| Requirement | Implementation |
|---|---|
| Zero network access | Release `AndroidManifest.xml` omits `INTERNET` and `ACCESS_NETWORK_STATE`, and sets `allowBackup="false"` and `usesCleartextTraffic="false"`. |
| Encryption at rest | SQLCipher AES-256 database, Android KeyStore AES-256-GCM passphrase wrapping, and per-record AES-256-GCM raw SMS encryption. |
| Android version support | `minSdk = 26` (Android 8.0) up to Android 14+ (`compileSdk` / `targetSdk` via Flutter). |

## Project Structure

```text
spendsense/
|-- android/app/src/
|   |-- main/
|   |   |-- AndroidManifest.xml
|   |   +-- kotlin/com/group6/spendsense/
|   |       |-- MainActivity.kt               # Platform channel host & runtime permissions
|   |       |-- SpendSenseBackend.kt          # App-wide singleton wiring
|   |       |-- bridge/                       # ChannelContract, PayloadSerializer, FlutterBridgeHandler
|   |       |-- budget/                       # BudgetAlertEngine, BudgetPeriodCalculator, Notifications
|   |       |-- data/                         # Room entities, DAOs, SpendSenseDatabase, Repository
|   |       |-- domain/                       # Enums, DomainModels, Expense classifiers
|   |       |-- security/                     # KeyStoreManager, DatabasePassphraseProvider, AesGcmCrypto
|   |       |-- telephony/                    # SmsBroadcastReceiver, SmsInboxScanner, SmsRegexParser, SampleSmsBank
|   |       +-- viewmodel/                    # SpendSenseViewModel
|   +-- test/kotlin/com/group6/spendsense/
|       |-- SmsParserAccuracyTest.kt          # 65-SMS accuracy and latency tests
|       |-- ExpenseClassifierTest.kt          # Classifier tests
|       |-- BudgetPeriodAndAlertTest.kt       # Budget window and threshold tests
|       +-- AesGcmCryptoTest.kt               # AES-256-GCM round-trip and tamper tests
|-- lib/
|   |-- main.dart                             # App entry point
|   |-- backend/                              # Dart platform channel client and models
|   +-- frontend/                             # Flutter screens, controllers, theme, and widgets
|-- test/widget_test.dart                     # Theme and widget tests
+-- BACKEND_API.md                            # Platform channel method and event reference
```

## QA & Evaluation Checklist

| Metric | Target | How to verify |
|---|---|---|
| SMS parsing accuracy | > 94% precision & recall | Run `.\gradlew.bat testDebugUnitTest` in `android/` (`SmsParserAccuracyTest` runs 65 SMS samples: 55 receipts + 10 OTP/promo/personal messages). |
| End-to-end latency | < 250 ms average (20 trials) | Open Style Studio > Security & Diagnostics, inject 20 sample SMS via SMS Simulator, and check the recorded average latency. |
| Offline isolation | 0 KB network traffic | Check Android Studio Network Profiler during SMS simulation, inbox import, and ledger browsing with Wi-Fi on and in Airplane Mode. |
| Cold startup with 500 rows | < 800 ms | Seed 500 benchmark rows in Security & Diagnostics, force-close the app, and measure startup in Android Studio Profiler. |

## Download & Install on Android (APK)

- Requirements: Android 8.0 (API 26) or newer. Works offline with no login.
- Download: [Latest SpendSense Release APK](https://github.com/richeeese/SpendSense/releases/latest) (see [Releases](https://github.com/richeeese/SpendSense/releases) for `spendsense-release.apk`).

### Installation steps
1. Download the `.apk` file on your Android phone.
2. Tap the downloaded file and allow installation from your browser/Files app if prompted. If Play Protect asks, choose "Install anyway".
3. Open SpendSense, open the SMS drawer, and tap **Grant SMS** and **Grant Alerts**.
   - On Android 13, 14, or 15, if SMS is grayed out as a restricted setting for sideloaded apps: open **Settings > Apps > SpendSense > three dots (top right) > Allow restricted settings**, then go to **Permissions** and allow **SMS** and **Notifications**.
4. Optional (Xiaomi, OPPO, Realme, Samsung): set **Settings > Apps > SpendSense > Battery** to **Unrestricted** so incoming SMS receipts are captured while the app is closed.
5. Optional: tap **Import Inbox SMS (30d)** in the SMS drawer to scan your last 30 days of financial SMS locally.

To publish a new APK release, push a version tag (`git tag v1.0.0 && git push origin v1.0.0`) or run the **Release Android APK** workflow under GitHub Actions.

## Building from Source

### Prerequisites
- Flutter SDK (`sdk: ^3.14.0`)
- Android Studio with Android SDK (API 26+ / API 34)
- `android/local.properties` pointing to your local `sdk.dir` and `flutter.sdk`

### Tests & analysis
```powershell
dart analyze lib test
flutter test

cd android
.\gradlew.bat testDebugUnitTest
```

### Run on emulator or physical device
```powershell
# Debug build
flutter run

# Release build (lets you turn off Developer Options afterward so GCash still opens)
flutter run --release
```

## References
- [BACKEND_API.md](BACKEND_API.md) - MethodChannel and EventChannel reference
- [lib/backend/README.md](lib/backend/README.md) - Dart backend client notes
- [lib/frontend/README.md](lib/frontend/README.md) - Frontend folder overview
