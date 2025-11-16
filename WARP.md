# WARP.md

This file provides guidance to WARP (warp.dev) when working with code in this repository.

## Common commands

All commands are intended to be run from the repository root, using the Flutter SDK.

- Install dependencies:
  - `flutter pub get`
- Run the app on a connected Android device/emulator:
  - `flutter run`
- Analyze/lint the codebase (uses `flutter_lints` via `analysis_options.yaml`):
  - `flutter analyze`
- Run all tests:
  - `flutter test`
- Run a specific test file (adjust the path as needed):
  - `flutter test test/<file>_test.dart`
- Build Android artifacts:
  - Debug APK: `flutter build apk --debug`
  - Release APK: `flutter build apk --release`
  - Play Store bundle: `flutter build appbundle --release`

If Android Gradle or SDK issues occur, prefer fixing them via the standard Flutter/Android tooling (Android Studio, `flutter doctor`) rather than ad‑hoc scripts.

## High-level architecture

This project is a Flutter (Dart 3) Android app implementing FitScroll/RepScroll: a fitness‑gated screen‑time manager for Instagram. The core behaviour is:

- Monitor Instagram foreground usage.
- Maintain a time bank of allowed usage.
- Block Instagram when the bank is empty using an overlay.
- Let the user earn more time by doing pushups detected via ML Kit pose detection.

Key layers and modules (focus on relationships, not exhaustive listings):

### 1. Flutter app composition

- Entry point: `lib/main.dart` wires up:
  - `MultiProvider` (notably `SettingsProvider`) for app configuration/state.
  - Initialization of `TimeBankManager`, `StatsService`, `BlockedAppsService`, `InstalledAppsService`, and `NotificationService`.
  - Integration with `flutter_foreground_task` to keep monitoring running in the background (Android foreground service under the hood).
  - Route graph for onboarding, dashboard, exercise camera, settings, stats, overlay, and app‑selection screens.
- The `lib/` tree is organized by concern:
  - `models/` – data types for daily and lifetime statistics and related aggregates.
  - `providers/` – `ChangeNotifier` classes for settings and global app state used by the UI.
  - `services/` – core business logic (time banking, Instagram monitoring, pushup detection, onboarding, permissions, notifications, stats, installed/blocked apps).
  - `screens/` – feature screens (onboarding flow, dashboard/stats, exercise camera, block overlay, app selection, settings, splash).
  - `widgets/` – reusable UI components for stats display, charts, progress rings, time display, etc.
  - `utils/` – cross‑cutting helpers such as date/time utilities and constants.
  - `theme/` – app theming (colors, typography, dark background gradients).
  - `overlay/` – entry point and wiring for the Android overlay UI used when time runs out.

### 2. Time bank and stats pipeline

- `TimeBankManager` (service)
  - Stores the remaining allowed screen time in seconds in `SharedPreferences`.
  - Exposes methods for:
    - Initializing and performing a daily reset to the configured limit.
    - Getting current balance in seconds/minutes.
    - Adding minutes (from valid pushups) and deducting a second at a time during monitored app usage.
  - Publishes a `Stream<int>` for the current balance in seconds, used to update UI and notifications in real time.
- `StatsService` (service)
  - Uses the same underlying storage to maintain daily and lifetime statistics: pushups performed, time earned, time used, streaks, and history.
  - Feeds data models in `models/stats_models.dart`, which back the dashboard and stats screens.
- UI consumption
  - Dashboard/stats screens subscribe to the time bank and stats streams (often via providers) to render progress bars, charts, and streak widgets.

### 3. App monitoring and blocking

- `AppUsageMonitor` / `InstagramMonitor` (services)
  - Poll Android’s `UsageStatsManager` (via the `usage_stats` plugin) on a fixed interval (configured in `FlutterForegroundTaskOptions`, e.g., every 5 seconds) to determine the current foreground app.
  - When Instagram (`com.instagram.android`) is detected in the foreground:
    - Call `TimeBankManager.deductSecond()` on each tick.
    - If there is remaining time, update the ongoing notification with the new balance.
    - If time reaches zero, trigger the overlay flow.
  - When Instagram is not foregrounded, maintain a non‑blocking notification summarizing remaining time.
- Overlay / blocking behavior
  - An Android overlay is displayed when the time bank hits zero while Instagram is in the foreground.
  - The overlay content is implemented in Flutter under `lib/screens/block_overlay_screen.dart` and driven either via `lib/overlay/overlay_main.dart` or via the foreground task.
  - Core UX decisions from the PRD:
    - Full‑screen overlay, non‑dismissible except via explicit actions.
    - Primary action: navigate into the exercise screen to earn more time.
    - Secondary action: send the user back to the launcher (“come back tomorrow”).

### 4. Pushup detection and earning time

- `PushupDetector` (service)
  - Wraps Google ML Kit Pose Detection (`google_mlkit_pose_detection`) in streaming mode.
  - Processes frames from the `camera` plugin, computing elbow angles from shoulder–elbow–wrist landmarks.
  - Implements a simple state machine (`up` → `down` transitions) with a minimum rep interval (e.g. 300 ms) to avoid “gaming” the system.
  - On each valid rep:
    - Increments a pushup counter and publishes it via a `Stream<int>`.
    - Calls `TimeBankManager.addMinutes(...)` using the configured exchange rate (e.g. 2 minutes per pushup by default).
- `ExerciseScreen`
  - Manages the camera, feeds frames into `PushupDetector`, and renders the live count, rep stage pill, and derived time earned (`count * rate`).
  - Provides a “Done” action that ends the exercise session and returns to the previous context (typically Instagram or the dashboard).

### 5. Onboarding, settings, and permissions

- Onboarding flow (`lib/screens/onboarding/`)
  - Multi‑screen flow for:
    - Introducing FitScroll/RepScroll and its core concept.
    - Requesting all required Android permissions (camera, overlay, usage access, notifications, foreground service/background exemptions).
    - Setting initial configuration: daily Instagram limit, pushup exchange rate, and other basic preferences.
    - Selecting which apps to block (initially focused on Instagram but architected to allow additional apps).
  - Enforces that required permissions are granted before enabling monitoring.
- `SettingsProvider` + settings screens
  - Persist user configuration (daily limit, exchange rate, reset time, blocked apps) in `SharedPreferences`.
  - Expose reactive settings to services (e.g., time bank reset target) and UI.
  - Settings screen surfaces:
    - Sliders for daily time and minutes‑per‑pushup.
    - Current day stats summary.
    - Permission status and actions to re‑open system settings.

### 6. Background/foreground service integration

- `flutter_foreground_task` is used to keep the Dart side running reliably in the background on Android:
  - Configured in `main()` with channel ID/name matching the monitor notification channel.
  - Sets an interval for periodic execution and opts into wake/wifi locks when necessary.
- Native Android side (as described in the PRD)
  - Foreground `Service` with a persistent notification that bridges into the Flutter logic.
  - Optional boot receiver to restart monitoring after device reboot.

### 7. Visual and UX structure

- `theme/app_theme.dart` defines a dark, fitness‑oriented style (animated gradients, contrasting highlight colors) used across screens.
- `widgets/` contains reusable building blocks:
  - Progress rings, bar charts, and weekly bar charts for stats.
  - Cards and tiles for stats/permissions.
  - Time display formatting that consumes models from `models/stats_models.dart` and helpers from `utils/date_helpers.dart`.

## Notes for future Warp agents

- The root docs (`README.md`, `fitscrollplan.md`, `GEMINI.md`, `QWEN.md`) are authoritative for requirements, UX, and architecture—consult them when making non‑trivial changes.
- When editing or adding features, keep the separation between layers:
  - UI in `screens/` + `widgets/`.
  - Business logic in `services/`.
  - State/configuration in `providers/` and `SharedPreferences`.
- Any new monitoring behaviour or blocked apps should integrate with the existing `TimeBankManager`, usage monitoring services, and notification pipeline rather than duplicating that logic.