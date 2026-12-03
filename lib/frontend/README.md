# Flutter Frontend (`lib/frontend/`)

This folder contains the Flutter screens, widgets, themes, and state controller for SpendSense. Native Android work (SMS parsing, classification, SQLCipher + KeyStore encryption, and local notifications) lives in Kotlin and is accessed through `lib/backend/`.

## Folder layout

- `theme/`: Light/Dark themes, color palettes, and design tokens.
- `screens/`: Main tabs (Home dashboards, Expenses/Analytics, Wallets, Ledger, and Onboarding).
- `widgets/`: Shared components, charts, wallet deck, logo/splash animation, and bottom-sheet modals.
- `controllers/`: `SpendSenseController`, which loads backend state and listens to `SpendSensePlatformService.instance.events`.

See [BACKEND_API.md](../../BACKEND_API.md) for the full list of channel methods and events.
