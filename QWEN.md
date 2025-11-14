# FitScroll - Fitness-Gated Social Media App

## Project Overview

FitScroll (also known as RepScroll in the code) is a Flutter-based Android application that gamifies social media usage by requiring users to earn screen time through physical exercise (specifically pushups). The app monitors Instagram usage in real-time, blocks access when the user's time bank is depleted, and requires users to perform pushups to earn additional time.

### Core Functionality
- **Real-time Instagram Usage Monitoring**: Tracks when Instagram is active and deducts time from the user's time bank
- **Pushup Detection**: Uses ML Kit Pose Detection to count pushups via the device's camera
- **Time Banking System**: Users earn time through exercise and spend it on social media
- **Blocking Overlay**: Shows a full-screen blocking interface when time runs out
- **Persistent Notifications**: Updates users on remaining time with ongoing notifications
- **Statistics Tracking**: Records daily pushups, earned time, and usage patterns

### Technologies Used
- **Framework**: Flutter (Dart)
- **Platform**: Android (API 26+)
- **ML Kit Pose Detection**: For pushup counting
- **Camera Integration**: For real-time exercise monitoring
- **Usage Stats API**: For app usage tracking
- **System Overlay Windows**: For blocking screen implementation
- **Background Services**: For continuous monitoring
- **State Management**: Provider pattern

## Project Structure

```
fitscroll/
├── android/                    # Android native code and configuration
├── lib/                        # Flutter application code
│   ├── models/                 # Data models
│   ├── overlay/                # Overlay screen implementations
│   ├── providers/              # State management providers
│   ├── screens/                # UI screens
│   ├── services/               # Business logic services
│   ├── theme/                  # App theming
│   ├── utils/                  # Utility functions
│   ├── widgets/                # Reusable UI components
│   └── main.dart              # Application entry point
├── pubspec.yaml              # Dependencies and project configuration
├── README.md                 # Basic Flutter project documentation
├── fitscrollplan.md          # Comprehensive product requirements document
└── analysis_options.yaml     # Code analysis configuration
```

## Key Files and Components

### Core Services (`lib/services/`)
- `time_bank_manager.dart`: Manages time balance and persistence
- `instagram_monitor.dart`: Tracks Instagram usage and deducts time
- `app_usage_monitor.dart`: General app usage monitoring system
- `pushup_detector.dart`: ML Kit-based pushup detection
- `notification_service.dart`: Handles ongoing notifications
- `blocked_apps_service.dart`: Manages list of blocked applications
- `stats_service.dart`: Tracks and manages usage statistics

### UI Screens (`lib/screens/`)
- `splash_screen.dart`: Initial app loading screen
- `onboarding/`: Setup screens for permissions and configuration
- `exercise_screen.dart`: Camera view for pushup counting
- `block_overlay_screen.dart`: Full-screen blocking interface
- `settings_screen.dart`: App configuration options
- `app_selection_screen.dart`: Select apps to block
- `_DashboardPage` (in main.dart): Main app dashboard

### State Management (`lib/providers/`)
- `settings_provider.dart`: Application settings management

## Building and Running

### Prerequisites
- Flutter SDK (3.0+)
- Android SDK with API level 26+
- Android device or emulator with camera

### Setup Commands
```bash
# Install dependencies
flutter pub get

# Run the application
flutter run

# Build APK for release
flutter build apk --release

# Build App Bundle for Play Store
flutter build appbundle --release

# Run tests
flutter test

# Analyze code
flutter analyze
```

### Required Permissions
The app requires several sensitive permissions to function:
- **Camera**: For pushup detection via pose estimation
- **Display Over Apps**: To show blocking overlay on Instagram
- **Usage Access**: To track which app is currently active
- **Notifications**: Persistent time remaining notification
- **Background Running**: To maintain monitoring service
- **Battery Optimization Exemption**: Prevent service from being killed

## Development Conventions

### Code Style
- Follows standard Flutter/Dart conventions
- Uses Material Design 3 components
- Provider pattern for state management
- Services follow single responsibility principle
- Proper error handling and logging

### Architecture Pattern
- **Presentation Layer**: UI screens and widgets
- **Business Logic Layer**: Services (TimeBank, InstagramMonitor, PushupDetector, etc.)
- **Data/Service Layer**: SharedPreferences, ML Kit, Camera, system APIs
- **Platform Layer**: Android-specific APIs

### Key Features Implementation

#### Time Banking System
- Stores time balance in seconds (integer)
- Persists to local storage (SharedPreferences)
- Updates in real-time during both usage and earning
- Resets daily at midnight using WorkManager

#### Pushup Detection Algorithm
Uses right arm keypoints (shoulder, elbow, wrist) to calculate angles:
- "Up" position: angle > 160°
- "Down" position: angle < 90° with previous "up" state
- Minimum 300ms interval between reps to prevent gaming
- Real-time feedback and time addition

#### Instagram Monitoring
- Checks foreground app every 1 second via UsageStatsManager
- Deducts 1 second from time bank when Instagram active
- Triggers block overlay when time reaches zero
- Updates notifications in real-time

## Testing Requirements

### Unit Tests
- Time Bank Manager operations
- Pushup detection logic
- Instagram monitoring functionality
- Statistics tracking

### Integration Tests
- Full workflow: permissions → setup → time earning → usage → blocking
- Camera functionality and pose detection accuracy
- Notification system updates
- Overlay appearance and behavior

### Performance Tests
- Camera processing maintains 15+ FPS
- Background service CPU usage <10% when active
- Battery drain <5% per hour
- Memory usage <150MB

## Configuration and Customization

### App Settings
- Daily Instagram time limit (0-180 minutes)
- Pushup exchange rate (1-5 minutes per pushup)
- Daily reset time
- Blocked applications selection

### Development Configuration
- Exchange rate: 2 minutes per pushup (default)
- Minimum rep interval: 300ms
- Notification update frequency: every 1 second
- Monitoring check interval: every 1 second

## Known Limitations and Technical Debt

### Current Limitations
1. **Android Only**: iOS has fundamental restrictions preventing app blocking
2. **Basic Form Detection**: Doesn't verify proper pushup form quality
3. **Single Exercise Type**: Only supports pushups
4. **Local Data Only**: No cloud backup or sync
5. **Limited Anti-Gaming**: Users could potentially cheat with videos/images

### Planned Improvements
- Refactor service architecture for better reliability
- Implement proper dependency injection
- Add comprehensive error logging
- Create automated testing suite
- Optimize ML Kit processing for better battery life

## Usage Instructions

### Initial Setup
1. Grant all required permissions during onboarding
2. Set daily Instagram time limit
3. Configure pushup exchange rate
4. Select apps to block

### Daily Usage
1. Open Instagram and use your available time
2. When time runs out, use the "Do Pushups to Unlock" option
3. Perform pushups in the exercise screen to earn more time
4. Return to Instagram to continue usage
5. Monitor your progress on the dashboard

The application is designed to gamify digital wellness by exchanging physical activity for screen time, encouraging users to be more mindful of their social media usage while increasing physical activity.