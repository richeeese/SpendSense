# Dart Backend Bridge (`lib/backend/`)

This folder holds the Dart client (`SpendSensePlatformService`) and data models for talking to the Kotlin backend in `android/app/src/main/kotlin/com/group6/spendsense/`.

- `models/`: Dart models and enums matching `PayloadSerializer.kt`.
- `services/`: `MethodChannel` (`com.group6.spendsense/backend`) and `EventChannel` (`com.group6.spendsense/events`) wrapper.
- `spendsense_backend.dart`: Barrel export used by `lib/frontend/`.

Keep changes here in sync with `ChannelContract.kt` and `FlutterBridgeHandler.kt`.
