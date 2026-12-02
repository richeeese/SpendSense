# SpendSense Dart Backend Bridge (`lib/backend/`)

**Owner:** Team Lead, Native Kotlin & Mobile Computing Systems Dev

This directory contains the headless, strongly-typed Dart facade (`SpendSensePlatformService`) and data models bridged to the native Kotlin core in `android/app/src/main/kotlin/com/group6/spendsense/`.

- `models/` — Immutable Dart models and enums matching Kotlin `PayloadSerializer` 1-to-1.
- `services/` — `MethodChannel` (`com.group6.spendsense/backend`) and `EventChannel` (`com.group6.spendsense/events`) client.
- `spendsense_backend.dart` — Single barrel export for `lib/frontend/`.

> Please coordinate with the backend lead before modifying files in `lib/backend/` or `android/` so the Kotlin ↔ Dart Platform Channel contract stays in sync.
