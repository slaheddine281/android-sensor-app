# StepQuest

Android fitness-RPG app built with Flutter. Combines a gamified marketplace, an accelerometer-driven exercise tracker, and the EcoFood nutrition module, all tied to a shared Coins/XP economy.

## Features

- **User space**: registration, login, profile, account settings, admin area, mock biometric unlock.
- **Marketplace**: 18 mock products, wallet, inventory, wishlist, character customization.
- **Exercices**: sensor-driven squat, sit-up, plank, wall sit, and balance challenges with calibration, ghost runs, Daily Mix, badges, streaks, adaptive difficulty, and Coins/XP rewards.
- **EcoFood**: fridge inventory (27 generic foods + live Open Food Facts lookup), quantity and portion-size controls, meal suggestions, meal journal, Android step counter, and calorie-burn tracking.
- **Offline-first**: local persistence via `shared_preferences`; optional Supabase sync is disabled by default.

## Setup

Requires Flutter 3.50.4+ (Dart 3.14.4+), Android SDK Build-Tools 36.

```powershell
flutter pub get
flutter run
```

Open the **root folder** in Android Studio, select a device/emulator, and press Run.

Runtime Android permissions: `INTERNET`, `ACTIVITY_RECOGNITION`, `BODY_SENSORS`.

## Optional Supabase sync

`lib/core/constants/supabase_constants.dart` keeps `SupabaseConstants.client` null until initialized. To enable cloud sync, apply the `supabase_exercises_schema.sql` schema to your own Supabase project and call `SupabaseConstants.initialize(url:, publishableKey:)` with your own credentials (via `--dart-define` or environment variables — never commit keys).

## Verification

```powershell
flutter analyze
flutter test
flutter build apk --debug
```
