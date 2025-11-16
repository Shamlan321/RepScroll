# Gemini Project Overview: FitScroll

## Project Overview

This project is a Flutter-based mobile application called **FitScroll**. It's a gamified screen time management tool that requires users to perform physical exercises (specifically, pushups) to earn screen time for social media apps like Instagram.

The application's architecture is centered around a few core components:

*   **Time Bank System:** Manages the user's screen time balance.
*   **Pushup Detection Engine:** Uses Google's ML Kit for pose detection to accurately count pushups.
*   **App Monitoring & Blocking:** A background service that monitors app usage and displays an overlay to block access when screen time runs out.
*   **Statistics & Gamification:** Tracks user progress and provides achievements and streaks to keep users motivated.

The app is built using the Flutter framework and Dart. It leverages several key packages for its functionality, including:

*   `google_mlkit_pose_detection` for exercise tracking.
*   `camera` for real-time video processing.
*   `usage_stats` and `flutter_overlay_window` for app monitoring and blocking.
*   `shared_preferences` for local data storage.
*   `provider` for state management.

## Building and Running

### Prerequisites

*   Flutter SDK (version 3.24+ recommended)
*   Android SDK (API 26+)
*   An Android device or emulator

### Setup

1.  **Get dependencies:**
    ```bash
    flutter pub get
    ```

### Running the App

1.  **Run the app:**
    ```bash
    flutter run
    ```

### Running Tests

1.  **Run unit tests:**
    ```bash
    flutter test
    ```

## Development Conventions

*   **Linting:** The project uses the standard `flutter_lints` package to enforce code quality and style. The linting rules are defined in the `analysis_options.yaml` file.
*   **State Management:** The project uses the `provider` package for state management.
*   **File Organization:** The `lib` directory is organized by feature, with subdirectories for `models`, `providers`, `screens`, `services`, `theme`, `utils`, and `widgets`.

## Key Files

*   `pubspec.yaml`: Defines the project's dependencies and metadata.
*   `README.md`: Provides a detailed overview of the project's architecture and features.
*   `lib/main.dart`: The main entry point of the application.
*   `lib/services/pushup_detector.dart`: (Assumed location) Contains the logic for pushup detection using ML Kit.
*   `lib/services/time_bank_service.dart`: (Assumed location) Manages the user's screen time balance.
*   `lib/services/app_monitoring_service.dart`: (Assumed location) Monitors app usage and handles the blocking overlay.
*   `analysis_options.yaml`: Configures the Dart analyzer and linter.
