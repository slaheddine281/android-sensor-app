# android-sensor-app (EcoFood)

Android (Kotlin + Jetpack Compose) app: **EcoFood** — track calories and get meal suggestions based on what's in your fridge.

## Sensor used (required, non-camera/mic/fingerprint)
- **TYPE_STEP_COUNTER** (pedometer) — counts steps to estimate calories burned (`ACTIVITY_RECOGNITION` permission on Android 10+).

## Pages
- **Home** — daily calorie goal/summary + live step count/burned calories.
- **Fridge** — select items you have.
- **Suggestions** — meals you can make from fridge items.
- **Detail** — meal info + log action.
- **Log** — logged meals / calories in.

## Setup
1. Install Android Studio (or Android SDK cmdline tools).
2. Ensure `JAVA_HOME` points to JDK 17/21 and Android SDK is at `C:\Android` (or update `local.properties` `sdk.dir`).
3. Open this folder in Android Studio and let it generate the Gradle wrapper / sync.
4. Run on a device or emulator (for step counter, a physical device is best).

## Branch
Work on `feat/food` (food-related).
