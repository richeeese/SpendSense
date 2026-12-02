# SpendSense Frontend (`lib/frontend/`)

**Owner:** Flutter UI/UX Dev, QA & Evaluation Lead

This directory is dedicated to SpendSense's Flutter presentation layer (Material 3 UI, screens, widgets, and UI state controllers). All native Android logic (GSM SMS interception, regex parsing, on-device classification, SQLCipher + Android KeyStore encryption, and local OS budget alerts) is handled by the Kotlin backend and exposed through `lib/backend/`.

## Folder Structure

- `theme/` — Material 3 `ThemeData`, color schemes, typography, and spacing tokens.
- `screens/` — Top-level pages:
  - Dashboard (total balance, weekly/monthly inflow & outflow charts, category breakdown)
  - Multi-Wallet Cards (Cash, GCash, Maya, GrabPay, Bank + tap-to-set opening balance / custom wallets)
  - Transactions Ledger (filters, search, `needsReview` one-tap correction, decrypted raw SMS viewer)
  - Budget Envelopes & Threshold Dials (Daily/Weekly/Monthly limits with 80%/100% alert indicators)
  - Onboarding (runtime SMS & Notification permission flow)
  - Simulated SMS Testing Drawer (powered by `getSampleSmsTemplates()` & `simulateSms()`)
- `widgets/` — Reusable UI components (wallet card, budget progress dial, manual entry modal, review dialog).
- `controllers/` — UI state controllers / notifiers subscribing to `SpendSensePlatformService.instance.events`.

## Quick Start

Import the typed backend facade in any controller or screen:

```dart
import 'package:spendsense/backend/spendsense_backend.dart';

final backend = SpendSensePlatformService.instance;
```

See [BACKEND_API.md](../../BACKEND_API.md) for the complete list of methods, models, and real-time `EventChannel` events.
When ready, replace the temporary debug harness in `lib/main.dart` with your root SpendSense app widget from `lib/frontend/`.
