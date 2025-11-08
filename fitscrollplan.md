# Product Requirements Document (PRD)
## FitScroll - Fitness-Gated Social Media App

**Version:** 1.0 (Initial Android Release)  
**Document Date:** November 4, 2025  
**Platform:** Android Only  
**Framework:** Flutter  
**Target API Level:** Android 8.0+ (API 26+)  
**Author:** Development Team

---

## Table of Contents
1. [Executive Summary](#1-executive-summary)
2. [Product Overview](#2-product-overview)
3. [User Flow](#3-user-flow)
4. [Feature Requirements](#4-feature-requirements)
5. [Technical Architecture](#5-technical-architecture)
6. [Tech Stack](#6-tech-stack)
7. [Implementation Details](#7-implementation-details)
8. [UI/UX Specifications](#8-uiux-specifications)
9. [Testing Requirements](#9-testing-requirements)
10. [Success Metrics](#10-success-metrics)
11. [Development Timeline](#11-development-timeline)
12. [Appendix](#12-appendix)

---

## 1. Executive Summary

FitScroll is a mobile application that gamifies social media usage by requiring users to earn screen time through physical exercise. Users must perform pushups to unlock time on Instagram. When their allocated time expires, the app blocks Instagram access until they either perform more pushups or wait until the next day.

### Core Value Proposition
Transform mindless scrolling into a health-positive activity by creating a direct exchange: physical exercise for social media time.

### Target User
Individuals who want to reduce excessive social media consumption while increasing physical activity (initially: solo developer/founder).

### Key Success Criteria
- Successfully track Instagram usage time
- Accurately count pushups via camera
- Block Instagram when time expires
- Display persistent time remaining notifications

---

## 2. Product Overview

### 2.1 Problem Statement
Users struggle with excessive Instagram usage and lack of physical activity. Existing screen time apps only provide passive tracking without enforcement mechanisms.

### 2.2 Solution
An active enforcement system that:
1. Monitors Instagram usage in real-time
2. Blocks access when time limit is reached
3. Requires physical pushups to earn additional time
4. Provides constant awareness via persistent notifications

### 2.3 MVP Scope
**In Scope:**
- Instagram monitoring only
- Pushup detection and counting
- Time bank system (1 pushup = 2 minutes)
- Overlay blocking screen
- Persistent time notification
- User-configurable daily time limit
- Basic settings interface

**Out of Scope (Future Versions):**
- Multiple social media apps
- Other exercise types
- iOS support
- Cloud sync/backup
- Social features
- Advanced analytics
- Form quality detection

---

## 3. User Flow

### 3.1 First Launch Flow
```
[App Launch]
    ↓
[Welcome Screen]
    ↓
[Permission Request Screen]
    ├─ Camera Permission
    ├─ Display Over Other Apps
    ├─ Usage Access Permission
    ├─ Notification Permission
    └─ Background Running (Battery Optimization Exemption)
    ↓
[Permissions Granted Check]
    ├─ All Granted → [Setup Complete]
    └─ Missing → [Show Why Needed + Settings Button]
    ↓
[Initial Configuration]
    ├─ Set Daily Instagram Time Limit (Default: 30 mins)
    └─ Test Pushup Detection (Optional Tutorial)
    ↓
[Dashboard] - App Ready
```

### 3.2 Normal Usage Flow
```
[User Opens Instagram]
    ↓
[Background Service Detects Instagram]
    ↓
[Start Time Deduction (1 sec intervals)]
    ↓
[Update Notification: "X minutes remaining"]
    ↓
[Time Bank = 0?]
    ├─ No → Continue monitoring
    └─ Yes → [Display Overlay Block Screen]
         ↓
    [User Options]
    ├─ "Come Back Tomorrow" → Close Instagram
    └─ "Do Pushups to Unlock"
         ↓
    [Camera Screen Opens]
         ↓
    [User Positions Phone & Does Pushups]
         ↓
    [Real-time Pushup Counter: +1 = +2 mins]
         ↓
    [User Clicks "Done"]
         ↓
    [Time Added to Bank]
         ↓
    [Return to Instagram] - Can Continue Using
```

### 3.3 Settings Configuration Flow
```
[User Opens FitScroll App]
    ↓
[Dashboard]
    ├─ View Time Remaining Today
    ├─ View Total Pushups Done
    └─ [Settings Button]
         ↓
    [Settings Screen]
    ├─ Daily Instagram Time Limit (Slider: 0-180 mins)
    ├─ Exchange Rate (1 pushup = X minutes, default: 2)
    ├─ Reset Daily Limit (Next Day Behavior)
    └─ Permissions Status & Recheck
```

---

## 4. Feature Requirements

### 4.1 Permission Management
**Priority:** P0 (Critical)

#### 4.1.1 Required Permissions
| Permission | Android Manifest | Runtime | Usage |
|------------|------------------|---------|-------|
| Camera | `CAMERA` | Yes | Pushup detection via pose estimation |
| Display Over Apps | `SYSTEM_ALERT_WINDOW` | Yes | Show blocking overlay on Instagram |
| Usage Access | `PACKAGE_USAGE_STATS` | Special | Track which app is currently active |
| Notifications | `POST_NOTIFICATIONS` | Yes (API 33+) | Persistent time remaining notification |
| Foreground Service | `FOREGROUND_SERVICE` | No | Background monitoring service |
| Battery Optimization | Request exemption | Special | Prevent service from being killed |

#### 4.1.2 Permission Request Flow
- **Screen 1:** Explain why each permission is needed with icons and clear descriptions
- **Screen 2:** Request permissions sequentially with context
- **Screen 3:** For special permissions (Usage Access, Overlay), provide "Open Settings" button with instructions
- **Validation:** Check all permissions granted before proceeding to dashboard
- **Handling Denials:** Show warnings that app won't function without permissions, offer to retry

**Acceptance Criteria:**
- [ ] All 6 permissions are requested on first launch
- [ ] User can't proceed without granting all permissions
- [ ] Clear explanation provided for each permission
- [ ] "Open Settings" button works for special permissions
- [ ] Permission status persists across app restarts
- [ ] User can re-check permissions from Settings screen

---

### 4.2 Instagram Usage Monitoring
**Priority:** P0 (Critical)

#### 4.2.1 Functionality
- Detect when Instagram app (`com.instagram.android`) comes to foreground
- Track usage time in real-time (1-second intervals)
- Deduct time from user's time bank
- Stop tracking when Instagram is closed or moved to background

#### 4.2.2 Technical Approach
```dart
// Pseudo-code structure
class InstagramMonitor {
  Timer? _checkTimer;
  String targetPackage = "com.instagram.android";
  
  void startMonitoring() {
    _checkTimer = Timer.periodic(Duration(seconds: 1), () async {
      String? currentApp = await getCurrentForegroundApp();
      
      if (currentApp == targetPackage) {
        bool hasTime = await TimeBank.deductSecond();
        
        if (!hasTime) {
          showBlockOverlay();
        } else {
          updateNotification();
        }
      }
    });
  }
}
```

#### 4.2.3 Edge Cases
- Handle Instagram being force-stopped
- Handle phone sleep/wake during Instagram usage
- Handle quick app switches (< 2 seconds, don't count)
- Handle app crashes or service being killed by system

**Acceptance Criteria:**
- [ ] Instagram usage is detected within 1 second of opening
- [ ] Time bank decreases by 1 second every second while Instagram is active
- [ ] Monitoring stops immediately when Instagram is closed
- [ ] Service continues running in background without battery drain issues
- [ ] Accurate time tracking even after device sleep/wake

---

### 4.3 Time Bank System
**Priority:** P0 (Critical)

#### 4.3.1 Time Storage
- Store time balance in seconds (integer)
- Persist to local storage (SharedPreferences)
- Update in real-time during both usage and earning

#### 4.3.2 Time Operations
```dart
class TimeBank {
  // Get current balance in minutes
  static Future<int> getBalanceMinutes();
  
  // Get current balance in seconds
  static Future<int> getBalanceSeconds();
  
  // Add time (from pushups)
  static Future<void> addMinutes(int minutes);
  
  // Deduct time (from Instagram usage)
  static Future<bool> deductSecond(); // Returns false if no time left
  
  // Reset daily limit (called at midnight)
  static Future<void> resetDailyLimit();
  
  // Get daily limit setting
  static Future<int> getDailyLimitMinutes();
  
  // Set daily limit setting
  static Future<void> setDailyLimitMinutes(int minutes);
}
```

#### 4.3.3 Daily Reset Logic
- At midnight (00:00 local time), reset time bank to user's configured daily limit
- Use background scheduled task (WorkManager)
- If app is not running at midnight, check on next launch and reset if needed

**Acceptance Criteria:**
- [ ] Time bank persists across app restarts
- [ ] Adding time is instantaneous and accurate
- [ ] Deducting time happens every second while Instagram is active
- [ ] Daily reset occurs at midnight automatically
- [ ] User can view current balance in dashboard
- [ ] Time can't go negative (stops at 0)

---

### 4.4 Pushup Detection System
**Priority:** P0 (Critical)

#### 4.4.1 Camera Integration
- Open front or rear camera (user preference)
- Display live camera feed
- Show visual guide for proper phone positioning
- Real-time pose detection overlay

#### 4.4.2 Pose Detection
**Library:** Google ML Kit Pose Detection
**Model:** Accurate mode (for better detection)

**Keypoints Used:**
- Right Shoulder (12)
- Right Elbow (14)
- Right Wrist (16)

**Algorithm:**
```dart
class PushupDetector {
  int count = 0;
  String stage = "up"; // "up" or "down"
  
  void processPose(Pose pose) {
    // Get keypoints
    PoseLandmark? shoulder = pose.landmarks[PoseLandmarkType.rightShoulder];
    PoseLandmark? elbow = pose.landmarks[PoseLandmarkType.rightElbow];
    PoseLandmark? wrist = pose.landmarks[PoseLandmarkType.rightWrist];
    
    if (shoulder != null && elbow != null && wrist != null) {
      double angle = calculateAngle(shoulder, elbow, wrist);
      
      // State machine logic
      if (angle > 160) {
        stage = "up";
      }
      
      if (angle < 90 && stage == "up") {
        stage = "down";
        count++;
        onPushupCompleted(); // Add 2 minutes to time bank
      }
    }
  }
  
  double calculateAngle(PoseLandmark a, PoseLandmark b, PoseLandmark c) {
    // Calculate angle at point b
    double radians = atan2(c.y - b.y, c.x - b.x) - 
                     atan2(a.y - b.y, a.x - b.x);
    double angle = radians.abs() * 180 / pi;
    return angle > 180 ? 360 - angle : angle;
  }
}
```

#### 4.4.3 User Experience During Exercise
- Large counter showing current pushup count
- Visual feedback when pushup is registered (✓ animation, haptic feedback)
- "Done" button to finish session
- Time earned display: "X pushups = Y minutes earned"

#### 4.4.4 Anti-Gaming Measures (Basic)
- Minimum time between reps (300ms) to prevent fast cheating
- Visual confirmation that person is detected in frame

**Acceptance Criteria:**
- [ ] Camera opens smoothly without lag
- [ ] Pose detection runs at minimum 15 FPS
- [ ] Pushups are counted accurately (>90% success rate)
- [ ] No false positives from random movements
- [ ] Time is added immediately after each valid pushup
- [ ] User can see real-time feedback of their form
- [ ] "Done" button closes camera and returns to previous screen

---

### 4.5 Block Overlay Screen
**Priority:** P0 (Critical)

#### 4.5.1 Trigger Condition
Display when:
- Instagram is in foreground AND
- Time bank balance = 0 seconds

#### 4.5.2 Overlay Implementation
**Type:** System Alert Window (requires `SYSTEM_ALERT_WINDOW` permission)

**Technical Approach:**
```dart
// Use flutter_windowmanager or system_alert_window package
class BlockOverlay {
  static void show() {
    // Create full-screen overlay over Instagram
    SystemAlertWindow.showSystemWindow(
      height: MediaQuery.of(context).size.height,
      width: MediaQuery.of(context).size.width,
      content: BlockScreen(),
    );
  }
}
```

#### 4.5.3 Screen Content
**Layout:**
```
┌─────────────────────────────────────┐
│                                     │
│         🚫 (Large Icon)             │
│                                     │
│      You've Reached Your            │
│         Daily Limit!                │
│                                     │
│   ┌─────────────────────────────┐  │
│   │  💪 Do Pushups to Unlock    │  │
│   │     (Earn Time Now)         │  │
│   └─────────────────────────────┘  │
│                                     │
│   ┌─────────────────────────────┐  │
│   │  ⏰ Come Back Tomorrow      │  │
│   │   (Resets at Midnight)      │  │
│   └─────────────────────────────┘  │
│                                     │
│   Time earned today: X mins         │
│   Pushups done today: Y             │
│                                     │
└─────────────────────────────────────┘
```

#### 4.5.4 Button Actions
**"Do Pushups to Unlock":**
- Dismiss overlay
- Open FitScroll app
- Navigate directly to camera/exercise screen
- User performs pushups
- After earning time, user can manually return to Instagram

**"Come Back Tomorrow":**
- Dismiss overlay
- Close Instagram app (send to home screen)
- Show toast: "Instagram will be available tomorrow at midnight"

#### 4.5.5 Overlay Behavior
- Covers entire screen (no way to dismiss without action)
- Back button disabled (can't navigate away)
- Non-dismissible (can't swipe away)
- Home button works (user can leave Instagram entirely)
- If user returns to Instagram with 0 time, overlay shows again

**Acceptance Criteria:**
- [ ] Overlay appears within 1 second of time reaching 0
- [ ] Overlay completely blocks Instagram content
- [ ] Both buttons work as specified
- [ ] Overlay persists until user takes action
- [ ] Overlay doesn't appear on other apps
- [ ] Design is clear and not confusing

---

### 4.6 Persistent Notification
**Priority:** P0 (Critical)

#### 4.6.1 Notification Requirements
- Always visible while app service is running
- Non-dismissible (ongoing notification)
- Updates every second while Instagram is active
- Shows time remaining in clear format

#### 4.6.2 Notification Content
**Title:** "FitScroll Active"

**Content (Dynamic):**
- When Instagram is NOT active: "Instagram time: 15 mins remaining"
- When Instagram IS active: "Instagram: 14:32 remaining ⏱️"
- When time is 0: "Instagram blocked - Do pushups to unlock! 💪"

**Actions (Optional):**
- "Do Pushups" - Opens app to exercise screen
- "Settings" - Opens app settings

#### 4.6.3 Visual Design
- App icon as notification icon
- Color: Green when time available, Red when blocked
- Progress bar showing time percentage used

**Technical Implementation:**
```dart
class NotificationService {
  static const int NOTIFICATION_ID = 1;
  static const String CHANNEL_ID = "fitscroll_monitor";
  
  static Future<void> initialize() async {
    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      CHANNEL_ID,
      'FitScroll Monitor',
      description: 'Shows remaining Instagram time',
      importance: Importance.low, // Low to not disturb
      playSound: false,
    );
    
    await flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);
  }
  
  static Future<void> updateNotification({
    required int minutesRemaining,
    required int secondsRemaining,
    required bool instagramActive,
  }) async {
    String content;
    if (minutesRemaining == 0 && secondsRemaining == 0) {
      content = "Instagram blocked - Do pushups to unlock! 💪";
    } else if (instagramActive) {
      content = "Instagram: ${minutesRemaining}:${secondsRemaining.toString().padLeft(2, '0')} remaining ⏱️";
    } else {
      content = "Instagram time: ${minutesRemaining} mins remaining";
    }
    
    await flutterLocalNotificationsPlugin.show(
      NOTIFICATION_ID,
      "FitScroll Active",
      content,
      NotificationDetails(
        android: AndroidNotificationDetails(
          CHANNEL_ID,
          'FitScroll Monitor',
          ongoing: true,
          autoCancel: false,
        ),
      ),
    );
  }
}
```

**Acceptance Criteria:**
- [ ] Notification appears when app monitoring starts
- [ ] Notification updates in real-time (every second when Instagram active)
- [ ] Notification can't be dismissed by user
- [ ] Notification persists across device reboots (if service is enabled)
- [ ] Notification actions work correctly
- [ ] Low battery impact from frequent updates

---

### 4.7 Settings Screen
**Priority:** P1 (High)

#### 4.7.1 Configurable Options

**Daily Instagram Time Limit**
- Type: Slider
- Range: 0 - 180 minutes (3 hours)
- Default: 30 minutes
- Step: 5 minutes
- Display: Show minutes and hours (e.g., "45 mins" or "1h 30m")

**Pushup Exchange Rate**
- Type: Number input or slider
- Range: 1 - 5 minutes per pushup
- Default: 2 minutes
- Display: "1 pushup = X minutes"

**Daily Reset Time**
- Type: Time picker
- Default: 00:00 (Midnight)
- Display: 12-hour or 24-hour based on system preference

**App Status Section**
- Show current time remaining today
- Show total pushups done today
- Show total time earned today
- "Reset Stats" button (for testing)

**Permissions Section**
- List all 6 permissions with status (✓ Granted / ✗ Denied)
- "Recheck Permissions" button
- "Open System Settings" button for each denied permission

#### 4.7.2 Settings Persistence
All settings stored in SharedPreferences and applied immediately.

**Acceptance Criteria:**
- [ ] All settings are easily accessible from dashboard
- [ ] Settings changes take effect immediately
- [ ] Settings persist across app restarts
- [ ] UI is clean and intuitive
- [ ] Input validation prevents invalid values

---

### 4.8 Dashboard / Home Screen
**Priority:** P1 (High)

#### 4.8.1 Layout Structure
```
┌─────────────────────────────────────┐
│  FitScroll                    [⚙️]  │
├─────────────────────────────────────┤
│                                     │
│      ⏰ Time Remaining Today        │
│                                     │
│          25 minutes                 │
│                                     │
│      ━━━━━━━━━━━━━━━━━━━━━━        │
│         Progress Bar                │
│                                     │
├─────────────────────────────────────┤
│                                     │
│   Today's Stats                     │
│                                     │
│   💪 Pushups Done: 15               │
│   ⏱️ Time Earned: 30 mins           │
│   📱 Instagram Used: 5 mins         │
│                                     │
├─────────────────────────────────────┤
│                                     │
│   ┌─────────────────────────────┐  │
│   │  💪 Do Pushups Now          │  │
│   └─────────────────────────────┘  │
│                                     │
│   Instagram Status: ✅ Available    │
│   (or 🚫 Blocked)                   │
│                                     │
└─────────────────────────────────────┘
```

#### 4.8.2 Real-Time Updates
- Time remaining updates every second when Instagram is active
- Stats update immediately when pushups are completed
- Instagram status badge shows current state

**Acceptance Criteria:**
- [ ] Dashboard loads quickly (<1 second)
- [ ] All data is accurate and real-time
- [ ] Navigation to other screens is smooth
- [ ] Visual design is clean and motivating

---

## 5. Technical Architecture

### 5.1 Architecture Overview

```
┌─────────────────────────────────────────────────┐
│              PRESENTATION LAYER                 │
│  ┌──────────┬──────────┬──────────┬──────────┐ │
│  │Dashboard │Settings  │Exercise  │Block     │ │
│  │Screen    │Screen    │Screen    │Overlay   │ │
│  └──────────┴──────────┴──────────┴──────────┘ │
└─────────────────────────────────────────────────┘
                      ↕
┌─────────────────────────────────────────────────┐
│              BUSINESS LOGIC LAYER               │
│  ┌──────────┬──────────┬──────────┬──────────┐ │
│  │Instagram │TimeBank  │Pushup    │Settings  │ │
│  │Monitor   │Manager   │Detector  │Manager   │ │
│  └──────────┴──────────┴──────────┴──────────┘ │
└─────────────────────────────────────────────────┘
                      ↕
┌─────────────────────────────────────────────────┐
│              DATA/SERVICE LAYER                 │
│  ┌──────────┬──────────┬──────────┬──────────┐ │
│  │Shared    │Foreground│ML Kit    │System    │ │
│  │Preferences│Service  │Pose      │Overlay   │ │
│  └──────────┴──────────┴──────────┴──────────┘ │
└─────────────────────────────────────────────────┘
                      ↕
┌─────────────────────────────────────────────────┐
│              PLATFORM LAYER (Android)           │
│  ┌──────────┬──────────┬──────────┬──────────┐ │
│  │Usage     │Camera    │Window    │Work      │ │
│  │Stats API │API       │Manager   │Manager   │ │
│  └──────────┴──────────┴──────────┴──────────┘ │
└─────────────────────────────────────────────────┘
```

### 5.2 Component Responsibilities

#### 5.2.1 Foreground Service (`MonitoringService.dart`)
**Purpose:** Continuously monitor app usage and manage time bank

**Responsibilities:**
- Check current foreground app every 1 second
- Deduct time when Instagram is active
- Trigger block overlay when time reaches 0
- Update persistent notification
- Handle daily reset at midnight

**Lifecycle:**
- Started on app launch after permissions granted
- Runs continuously until user explicitly stops it
- Restarts automatically if killed by system (START_STICKY)

#### 5.2.2 Instagram Monitor (`instagram_monitor.dart`)
**Purpose:** Detect and track Instagram usage

**Methods:**
```dart
class InstagramMonitor {
  static const String INSTAGRAM_PACKAGE = "com.instagram.android";
  
  Future<bool> isInstagramActive();
  Future<void> startTracking();
  Future<void> stopTracking();
  Stream<bool> get instagramActiveStream;
}
```

#### 5.2.3 Time Bank Manager (`time_bank_manager.dart`)
**Purpose:** Manage time balance and persistence

**Methods:**
```dart
class TimeBankManager {
  Future<void> initialize();
  Future<int> getBalanceSeconds();
  Future<void> addMinutes(int minutes);
  Future<bool> deductSecond();
  Future<void> resetToDaily Limit();
  Future<void> setDailyLimit(int minutes);
  Stream<int> get balanceStream;
}
```

#### 5.2.4 Pushup Detector (`pushup_detector.dart`)
**Purpose:** Process camera feed and count pushups

**Methods:**
```dart
class PushupDetector {
  Future<void> initialize();
  void processPose(Pose pose);
  int get currentCount;
  String get currentStage;
  Stream<int> get countStream;
  void reset();
}
```

### 5.3 Data Flow Examples

#### Example 1: Instagram Usage Tracking
```
1. User opens Instagram
2. MonitoringService detects via UsageStatsManager
3. InstagramMonitor.startTracking() called
4. Every 1 second:
   - TimeBankManager.deductSecond()
   - If balance > 0: Update notification
   - If balance = 0: Show block overlay
5. User closes Instagram
6. InstagramMonitor.stopTracking() called
```

#### Example 2: Earning Time via Pushups
```
1. User clicks "Do Pushups" button
2. Navigate to ExerciseScreen
3. Camera opens with ML Kit pose detection
4. User performs pushup:
   - PushupDetector.processPose() detects valid rep
   - countStream emits new count
   - TimeBankManager.addMinutes(2) called immediately
5. User clicks "Done"
6. Return to previous screen
7. Time is now available for Instagram use
```

---

## 6. Tech Stack

### 6.1 Core Technologies

| Component | Technology | Version | Purpose |
|-----------|-----------|---------|---------|
| Framework | Flutter | 3.24+ | Cross-platform UI framework |
| Language | Dart | 3.0+ | Programming language |
| Platform | Android | API 26+ (8.0+) | Target operating system |
| IDE | Android Studio / VS Code | Latest | Development environment |

### 6.2 Flutter Dependencies

#### Required Packages (`pubspec.yaml`)
```yaml
name: fitscroll
description: Fitness-gated social media app
version: 1.0.0

environment:
  sdk: '>=3.0.0 <4.0.0'

dependencies:
  flutter:
    sdk: flutter

  # Pose Detection
  google_mlkit_pose_detection: ^0.12.0
  
  # Camera
  camera: ^0.10.5+5
  
  # App Usage Tracking
  usage_stats: ^1.3.0
  app_usage: ^2.0.2
  
  # Overlay Window
  system_alert_window: ^2.0.0
  flutter_overlay_window: ^0.4.5
  
  # Local Storage
  shared_preferences: ^2.2.2
  
  # Notifications
  flutter_local_notifications: ^16.2.0
  
  # Background Service
  flutter_foreground_task: ^6.1.0
  
  # Scheduled Tasks
  workmanager: ^0.5.2
  
  # Permissions
  permission_handler: ^11.1.0
  
  # UI/UX
  provider: ^6.1.1
  intl: ^0.18.1
  
  # Utilities
  wakelock: ^0.6.2
  device_info_plus: ^9.1.1

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^3.0.0
```

### 6.3 Android-Specific Configuration

#### `android/app/build.gradle`
```gradle
android {
    namespace "com.fitscroll.app"
    compileSdkVersion 34
    
    defaultConfig {
        applicationId "com.fitscroll.app"
        minSdkVersion 26  // Android 8.0
        targetSdkVersion 34
        versionCode 1
        versionName "1.0.0"
    }
    
    buildTypes {
        release {
            signingConfig signingConfigs.release
            minifyEnabled true
            shrinkResources true
        }
    }
}

dependencies {
    implementation 'androidx.work:work-runtime:2.8.1'
}
```

#### `android/app/src/main/AndroidManifest.xml`
```xml
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    
    <!-- Permissions -->
    <uses-permission android:name="android.permission.CAMERA"/>
    <uses-permission android:name="android.permission.SYSTEM_ALERT_WINDOW"/>
    <uses-permission android:name="android.permission.PACKAGE_USAGE_STATS"
        tools:ignore="ProtectedPermissions"/>
    <uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
    <uses-permission android:name="android.permission.FOREGROUND_SERVICE"/>
    <uses-permission android:name="android.permission.FOREGROUND_SERVICE_CAMERA"/>
    <uses-permission android:name="android.permission.WAKE_LOCK"/>
    <uses-permission android:name="android.permission.REQUEST_IGNORE_BATTERY_OPTIMIZATIONS"/>
    <uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>
    
    <application
        android:label="FitScroll"
        android:icon="@mipmap/ic_launcher">
        
        <!-- Main Activity -->
        <activity
            android:name=".MainActivity"
            android:exported="true"
            android:launchMode="singleTop">
            <intent-filter>
                <action android:name="android.intent.action.MAIN"/>
                <category android:name="android.intent.category.LAUNCHER"/>
            </intent-filter>
        </activity>
        
        <!-- Foreground Service -->
        <service
            android:name=".MonitoringService"
            android:enabled="true"
            android:exported="false"
            android:foregroundServiceType="camera"/>
        
        <!-- Boot Receiver -->
        <receiver
            android:name=".BootReceiver"
            android:enabled="true"
            android:exported="true">
            <intent-filter>
                <action android:name="android.intent.action.BOOT_COMPLETED"/>
            </intent-filter>
        </receiver>
        
        <!-- WorkManager -->
        <provider
            android:name="androidx.startup.InitializationProvider"
            android:authorities="${applicationId}.androidx-startup"
            android:exported="false"/>
            
    </application>
</manifest>
```

### 6.4 Development Tools

| Tool | Purpose |
|------|---------|
| Git | Version control |
| GitHub/GitLab | Code repository |
| Firebase Crashlytics | Crash reporting (optional) |
| Android Studio Profiler | Performance monitoring |
| Flutter DevTools | Debugging and profiling |

---

## 7. Implementation Details

### 7.1 Project Structure

```
fitscroll/
├── android/
│   ├── app/
│   │   ├── src/main/
│   │   │   ├── AndroidManifest.xml
│   │   │   ├── kotlin/com/fitscroll/app/
│   │   │   │   ├── MainActivity.kt
│   │   │   │   ├── MonitoringService.kt
│   │   │   │   └── BootReceiver.kt
│   │   └── build.gradle
│   └── build.gradle
├── lib/
│   ├── main.dart
│   ├── models/
│   │   ├── exercise_session.dart
│   │   ├── usage_log.dart
│   │   └── app_settings.dart
│   ├── services/
│   │   ├── instagram_monitor.dart
│   │   ├── time_bank_manager.dart
│   │   ├── pushup_detector.dart
│   │   ├── notification_service.dart
│   │   ├── permission_service.dart
│   │   └── storage_service.dart
│   ├── screens/
│   │   ├── splash_screen.dart
│   │   ├── onboarding/
│   │   │   ├── welcome_screen.dart
│   │   │   ├── permissions_screen.dart
│   │   │   └── setup_screen.dart
│   │   ├── dashboard_screen.dart
│   │   ├── exercise_screen.dart
│   │   ├── settings_screen.dart
│   │   └── block_overlay_screen.dart
│   ├── widgets/
│   │   ├── time_display.dart
│   │   ├── pushup_counter.dart
│   │   ├── stats_card.dart
│   │   └── permission_item.dart
│   ├── utils/
│   │   ├── constants.dart
│   │   ├── angle_calculator.dart
│   │   └── date_helpers.dart
│   └── providers/
│       ├── app_state_provider.dart
│       └── settings_provider.dart
├── test/
├── pubspec.yaml
└── README.md
```

### 7.2 Key Implementation Files

#### 7.2.1 `lib/main.dart`
```dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'services/notification_service.dart';
import 'services/permission_service.dart';
import 'providers/app_state_provider.dart';
import 'screens/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize services
  await NotificationService.initialize();
  
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AppStateProvider()),
      ],
      child: FitScrollApp(),
    ),
  );
}

class FitScrollApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FitScroll',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
      ),
      home: SplashScreen(),
      routes: {
        '/onboarding': (context) => WelcomeScreen(),
        '/dashboard': (context) => DashboardScreen(),
        '/exercise': (context) => ExerciseScreen(),
        '/settings': (context) => SettingsScreen(),
        '/blocked': (context) => BlockOverlayScreen(),
      },
    );
  }
}
```

#### 7.2.2 `lib/services/time_bank_manager.dart`
```dart
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';

class TimeBankManager {
  static const String _keyBalanceSeconds = 'time_balance_seconds';
  static const String _keyDailyLimit = 'daily_limit_minutes';
  static const String _keyLastResetDate = 'last_reset_date';
  
  static final StreamController<int> _balanceController = 
      StreamController<int>.broadcast();
  
  static Stream<int> get balanceStream => _balanceController.stream;
  
  // Initialize and check if daily reset is needed
  static Future<void> initialize() async {
    await _checkDailyReset();
  }
  
  // Get current balance in seconds
  static Future<int> getBalanceSeconds() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_keyBalanceSeconds) ?? 0;
  }
  
  // Get current balance in minutes
  static Future<int> getBalanceMinutes() async {
    int seconds = await getBalanceSeconds();
    return (seconds / 60).floor();
  }
  
  // Add time from pushups
  static Future<void> addMinutes(int minutes) async {
    final prefs = await SharedPreferences.getInstance();
    int currentSeconds = await getBalanceSeconds();
    int newBalance = currentSeconds + (minutes * 60);
    
    await prefs.setInt(_keyBalanceSeconds, newBalance);
    _balanceController.add(newBalance);
    
    print('[TimeBank] Added $minutes minutes. New balance: ${newBalance ~/ 60} mins');
  }
  
  // Deduct one second (called every second during Instagram usage)
  static Future<bool> deductSecond() async {
    final prefs = await SharedPreferences.getInstance();
    int currentSeconds = await getBalanceSeconds();
    
    if (currentSeconds <= 0) {
      return false; // No time left
    }
    
    int newBalance = currentSeconds - 1;
    await prefs.setInt(_keyBalanceSeconds, newBalance);
    _balanceController.add(newBalance);
    
    return true; // Time successfully deducted
  }
  
  // Get daily limit setting
  static Future<int> getDailyLimitMinutes() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_keyDailyLimit) ?? 30; // Default 30 minutes
  }
  
  // Set daily limit
  static Future<void> setDailyLimitMinutes(int minutes) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyDailyLimit, minutes);
  }
  
  // Reset to daily limit (called at midnight or on first launch of day)
  static Future<void> resetToDailyLimit() async {
    final prefs = await SharedPreferences.getInstance();
    int dailyLimit = await getDailyLimitMinutes();
    
    await prefs.setInt(_keyBalanceSeconds, dailyLimit * 60);
    await prefs.setString(_keyLastResetDate, _getTodayDateString());
    
    _balanceController.add(dailyLimit * 60);
    
    print('[TimeBank] Reset to daily limit: $dailyLimit minutes');
  }
  
  // Check if daily reset is needed
  static Future<void> _checkDailyReset() async {
    final prefs = await SharedPreferences.getInstance();
    String? lastReset = prefs.getString(_keyLastResetDate);
    String today = _getTodayDateString();
    
    if (lastReset == null || lastReset != today) {
      await resetToDailyLimit();
    }
  }
  
  // Helper to get today's date as string (YYYY-MM-DD)
  static String _getTodayDateString() {
    DateTime now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }
  
  // Dispose stream controller
  static void dispose() {
    _balanceController.close();
  }
}
```

#### 7.2.3 `lib/services/instagram_monitor.dart`
```dart
import 'dart:async';
import 'package:usage_stats/usage_stats.dart';
import 'time_bank_manager.dart';
import 'notification_service.dart';

class InstagramMonitor {
  static const String INSTAGRAM_PACKAGE = 'com.instagram.android';
  
  Timer? _monitoringTimer;
  bool _isInstagramActive = false;
  
  final StreamController<bool> _activeController = 
      StreamController<bool>.broadcast();
  
  Stream<bool> get instagramActiveStream => _activeController.stream;
  
  // Start monitoring
  Future<void> startMonitoring() async {
    print('[InstagramMonitor] Starting monitoring service...');
    
    _monitoringTimer?.cancel();
    _monitoringTimer = Timer.periodic(Duration(seconds: 1), (timer) async {
      await _checkCurrentApp();
    });
  }
  
  // Stop monitoring
  void stopMonitoring() {
    print('[InstagramMonitor] Stopping monitoring service...');
    _monitoringTimer?.cancel();
    _monitoringTimer = null;
  }
  
  // Check if Instagram is currently in foreground
  Future<void> _checkCurrentApp() async {
    try {
      String? currentApp = await _getCurrentForegroundApp();
      bool isInstagram = currentApp == INSTAGRAM_PACKAGE;
      
      if (isInstagram != _isInstagramActive) {
        _isInstagramActive = isInstagram;
        _activeController.add(isInstagram);
        
        if (isInstagram) {
          print('[InstagramMonitor] Instagram opened');
        } else {
          print('[InstagramMonitor] Instagram closed');
        }
      }
      
      if (_isInstagramActive) {
        // Deduct time
        bool hasTime = await TimeBankManager.deductSecond();
        
        if (!hasTime) {
          // Time ran out - show block overlay
          await _showBlockOverlay();
        } else {
          // Update notification
          int balance = await TimeBankManager.getBalanceSeconds();
          await NotificationService.updateNotification(
            minutesRemaining: balance ~/ 60,
            secondsRemaining: balance % 60,
            instagramActive: true,
          );
        }
      } else {
        // Update notification (Instagram not active)
        int balance = await TimeBankManager.getBalanceSeconds();
        await NotificationService.updateNotification(
          minutesRemaining: balance ~/ 60,
          secondsRemaining: balance % 60,
          instagramActive: false,
        );
      }
      
    } catch (e) {
      print('[InstagramMonitor] Error checking app: $e');
    }
  }
  
  // Get current foreground app
  Future<String?> _getCurrentForegroundApp() async {
    DateTime endDate = DateTime.now();
    DateTime startDate = endDate.subtract(Duration(seconds: 2));
    
    List<UsageInfo> usageStats = await UsageStats.queryUsageStats(
      startDate,
      endDate,
    );
    
    if (usageStats.isNotEmpty) {
      // Sort by last time used
      usageStats.sort((a, b) {
        int aTime = int.tryParse(a.lastTimeUsed ?? '0') ?? 0;
        int bTime = int.tryParse(b.lastTimeUsed ?? '0') ?? 0;
        return bTime.compareTo(aTime);
      });
      
      return usageStats.first.packageName;
    }
    
    return null;
  }
  
  // Show block overlay
  Future<void> _showBlockOverlay() async {
    // This will be implemented using system_alert_window
    // or flutter_overlay_window package
    print('[InstagramMonitor] Showing block overlay');
    
    // Implementation depends on chosen overlay package
    // Example with system_alert_window:
    /*
    await SystemAlertWindow.showSystemWindow(
      height: 700,
      width: 400,
      gravity: SystemWindowGravity.CENTER,
      notificationTitle: "FitScroll",
      notificationBody: "Time's up!",
    );
    */
  }
  
  // Dispose
  void dispose() {
    stopMonitoring();
    _activeController.close();
  }
}
```

#### 7.2.4 `lib/services/pushup_detector.dart`
```dart
import 'dart:async';
import 'dart:math';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'time_bank_manager.dart';

class PushupDetector {
  final PoseDetector _poseDetector = PoseDetector(
    options: PoseDetectorOptions(
      mode: PoseDetectionMode.stream,
      model: PoseDetectionModel.accurate,
    ),
  );
  
  int _count = 0;
  String _stage = 'up'; // 'up' or 'down'
  DateTime? _lastRepTime;
  static const int MIN_REP_INTERVAL_MS = 300; // Minimum 300ms between reps
  
  final StreamController<int> _countController = 
      StreamController<int>.broadcast();
  final StreamController<String> _stageController = 
      StreamController<String>.broadcast();
  
  Stream<int> get countStream => _countController.stream;
  Stream<String> get stageStream => _stageController.stream;
  
  int get currentCount => _count;
  String get currentStage => _stage;
  
  // Process pose from camera frame
  Future<void> processPose(InputImage inputImage) async {
    try {
      final poses = await _poseDetector.processImage(inputImage);
      
      if (poses.isEmpty) return;
      
      final pose = poses.first;
      _analyzePushup(pose);
      
    } catch (e) {
      print('[PushupDetector] Error processing pose: $e');
    }
  }
  
  // Analyze pose for pushup detection
  void _analyzePushup(Pose pose) {
    // Get right arm keypoints
    final rightShoulder = pose.landmarks[PoseLandmarkType.rightShoulder];
    final rightElbow = pose.landmarks[PoseLandmarkType.rightElbow];
    final rightWrist = pose.landmarks[PoseLandmarkType.rightWrist];
    
    if (rightShoulder == null || rightElbow == null || rightWrist == null) {
      return; // Missing keypoints
    }
    
    // Calculate elbow angle
    double angle = _calculateAngle(
      rightShoulder.x, rightShoulder.y,
      rightElbow.x, rightElbow.y,
      rightWrist.x, rightWrist.y,
    );
    
    // Pushup state machine
    if (angle > 160 && _stage != 'up') {
      _stage = 'up';
      _stageController.add(_stage);
      print('[PushupDetector] Stage: UP (angle: ${angle.toInt()}°)');
    }
    
    if (angle < 90 && _stage == 'up') {
      // Check minimum time between reps
      DateTime now = DateTime.now();
      if (_lastRepTime != null) {
        int timeSinceLastRep = now.difference(_lastRepTime!).inMilliseconds;
        if (timeSinceLastRep < MIN_REP_INTERVAL_MS) {
          return; // Too fast, ignore
        }
      }
      
      _stage = 'down';
      _count++;
      _lastRepTime = now;
      
      _stageController.add(_stage);
      _countController.add(_count);
      
      // Add time to bank (1 pushup = 2 minutes)
      TimeBankManager.addMinutes(2);
      
      print('[PushupDetector] Pushup #$_count completed! (angle: ${angle.toInt()}°)');
    }
  }
  
  // Calculate angle between three points (in degrees)
  double _calculateAngle(double x1, double y1, double x2, double y2, double x3, double y3) {
    double radians = atan2(y3 - y2, x3 - x2) - atan2(y1 - y2, x1 - x2);
    double angle = radians.abs() * 180 / pi;
    return angle > 180 ? 360 - angle : angle;
  }
  
  // Reset counter (for new session)
  void reset() {
    _count = 0;
    _stage = 'up';
    _lastRepTime = null;
    _countController.add(_count);
    _stageController.add(_stage);
  }
  
  // Dispose
  void dispose() {
    _poseDetector.close();
    _countController.close();
    _stageController.close();
  }
}
```

#### 7.2.5 `lib/services/notification_service.dart`
```dart
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  static const int NOTIFICATION_ID = 1;
  static const String CHANNEL_ID = 'fitscroll_monitor';
  static const String CHANNEL_NAME = 'FitScroll Monitor';
  
  static final FlutterLocalNotificationsPlugin _notifications = 
      FlutterLocalNotificationsPlugin();
  
  // Initialize notification service
  static Future<void> initialize() async {
    // Android initialization settings
    const AndroidInitializationSettings androidInit = 
        AndroidInitializationSettings('@mipmap/ic_launcher');
    
    const InitializationSettings initSettings = 
        InitializationSettings(android: androidInit);
    
    await _notifications.initialize(initSettings);
    
    // Create notification channel
    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      CHANNEL_ID,
      CHANNEL_NAME,
      description: 'Shows remaining Instagram time',
      importance: Importance.low,
      playSound: false,
      enableVibration: false,
    );
    
    await _notifications
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);
  }
  
  // Update notification with current time status
  static Future<void> updateNotification({
    required int minutesRemaining,
    required int secondsRemaining,
    required bool instagramActive,
  }) async {
    String content;
    
    if (minutesRemaining == 0 && secondsRemaining == 0) {
      content = 'Instagram blocked - Do pushups to unlock! 💪';
    } else if (instagramActive) {
      String timeStr = '$minutesRemaining:${secondsRemaining.toString().padLeft(2, '0')}';
      content = 'Instagram: $timeStr remaining ⏱️';
    } else {
      content = 'Instagram time: $minutesRemaining mins remaining';
    }
    
    await _notifications.show(
      NOTIFICATION_ID,
      'FitScroll Active',
      content,
      NotificationDetails(
        android: AndroidNotificationDetails(
          CHANNEL_ID,
          CHANNEL_NAME,
          channelDescription: 'Shows remaining Instagram time',
          importance: Importance.low,
          priority: Priority.low,
          ongoing: true,
          autoCancel: false,
          playSound: false,
          enableVibration: false,
        ),
      ),
    );
  }
  
  // Remove notification
  static Future<void> cancelNotification() async {
    await _notifications.cancel(NOTIFICATION_ID);
  }
}
```

#### 7.2.6 `lib/screens/exercise_screen.dart`
```dart
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import '../services/pushup_detector.dart';

class ExerciseScreen extends StatefulWidget {
  @override
  _ExerciseScreenState createState() => _ExerciseScreenState();
}

class _ExerciseScreenState extends State<ExerciseScreen> {
  CameraController? _cameraController;
  PushupDetector _detector = PushupDetector();
  bool _isProcessing = false;
  int _currentCount = 0;
  String _currentStage = 'up';
  
  @override
  void initState() {
    super.initState();
    _initializeCamera();
    _listenToDetector();
  }
  
  Future<void> _initializeCamera() async {
    final cameras = await availableCameras();
    final frontCamera = cameras.firstWhere(
      (camera) => camera.lensDirection == CameraLensDirection.front,
      orElse: () => cameras.first,
    );
    
    _cameraController = CameraController(
      frontCamera,
      ResolutionPreset.medium,
      enableAudio: false,
    );
    
    await _cameraController!.initialize();
    
    _cameraController!.startImageStream((image) {
      if (!_isProcessing) {
        _isProcessing = true;
        _processCameraImage(image);
      }
    });
    
    setState(() {});
  }
  
  void _listenToDetector() {
    _detector.countStream.listen((count) {
      setState(() {
        _currentCount = count;
      });
    });
    
    _detector.stageStream.listen((stage) {
      setState(() {
        _currentStage = stage;
      });
    });
  }
  
  Future<void> _processCameraImage(CameraImage image) async {
    final inputImage = _convertCameraImage(image);
    if (inputImage != null) {
      await _detector.processPose(inputImage);
    }
    _isProcessing = false;
  }
  
  InputImage? _convertCameraImage(CameraImage image) {
    // Convert CameraImage to InputImage for ML Kit
    // Implementation details depend on camera format
    try {
      final WriteBuffer allBytes = WriteBuffer();
      for (Plane plane in image.planes) {
        allBytes.putUint8List(plane.bytes);
      }
      final bytes = allBytes.done().buffer.asUint8List();
      
      final imageRotation = InputImageRotation.rotation0deg;
      
      final inputImageData = InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: imageRotation,
        format: InputImageFormat.nv21,
        bytesPerRow: image.planes[0].bytesPerRow,
      );
      
      return InputImage.fromBytes(
        bytes: bytes,
        metadata: inputImageData,
      );
    } catch (e) {
      print('Error converting image: $e');
      return null;
    }
  }
  
  @override
  Widget build(BuildContext context) {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Camera preview
          Positioned.fill(
            child: CameraPreview(_cameraController!),
          ),
          
          // Pushup counter overlay
          Positioned(
            top: 100,
            left: 0,
            right: 0,
            child: Center(
              child: Column(
                children: [
                  Text(
                    '$_currentCount',
                    style: TextStyle(
                      fontSize: 120,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      shadows: [
                        Shadow(
                          blurRadius: 10.0,
                          color: Colors.black,
                          offset: Offset(2.0, 2.0),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    'PUSHUPS',
                    style: TextStyle(
                      fontSize: 24,
                      color: Colors.white,
                      letterSpacing: 2,
                    ),
                  ),
                  SizedBox(height: 20),
                  Text(
                    '$_currentCount pushups = ${_currentCount * 2} minutes',
                    style: TextStyle(
                      fontSize: 18,
                      color: Colors.greenAccent,
                    ),
                  ),
                ],
              ),
            ),
          ),
          
          // Stage indicator
          Positioned(
            bottom: 150,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                  color: _currentStage == 'down' 
                      ? Colors.green.withOpacity(0.8) 
                      : Colors.orange.withOpacity(0.8),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _currentStage.toUpperCase(),
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
          
          // Done button
          Positioned(
            bottom: 50,
            left: 0,
            right: 0,
            child: Center(
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  padding: EdgeInsets.symmetric(horizontal: 50, vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),
                child: Text(
                  'DONE',
                  style: TextStyle(fontSize: 20, color: Colors.white),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
  
  @override
  void dispose() {
    _cameraController?.dispose();
    _detector.dispose();
    super.dispose();
  }
}
```

### 7.3 Android Native Code

#### 7.3.1 `android/app/src/main/kotlin/com/fitscroll/app/MainActivity.kt`
```kotlin
package com.fitscroll.app

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import android.content.Intent
import android.os.Build

class MainActivity: FlutterActivity() {
    private val CHANNEL = "com.fitscroll.app/monitoring"
    
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler {
            call, result ->
            when (call.method) {
                "startService" -> {
                    startMonitoringService()
                    result.success(true)
                }
                "stopService" -> {
                    stopMonitoringService()
                    result.success(true)
                }
                else -> {
                    result.notImplemented()
                }
            }
        }
    }
    
    private fun startMonitoringService() {
        val serviceIntent = Intent(this, MonitoringService::class.java)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            startForegroundService(serviceIntent)
        } else {
            startService(serviceIntent)
        }
    }
    
    private fun stopMonitoringService() {
        val serviceIntent = Intent(this, MonitoringService::class.java)
        stopService(serviceIntent)
    }
}
```

#### 7.3.2 `android/app/src/main/kotlin/com/fitscroll/app/MonitoringService.kt`
```kotlin
package com.fitscroll.app

import android.app.*
import android.content.Intent
import android.os.Build
import android.os.IBinder
import androidx.core.app.NotificationCompat

class MonitoringService : Service() {
    
    companion object {
        const val NOTIFICATION_ID = 1
        const val CHANNEL_ID = "fitscroll_monitor"
    }
    
    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        createNotificationChannel()
        
        val notification = createNotification()
        startForeground(NOTIFICATION_ID, notification)
        
        // The actual monitoring logic is handled by Flutter/Dart code
        // This service just keeps the app alive in the background
        
        return START_STICKY
    }
    
    override fun onBind(intent: Intent?): IBinder? {
        return null
    }
    
    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "FitScroll Monitor",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "Shows remaining Instagram time"
                setSound(null, null)
                enableVibration(false)
            }
            
            val notificationManager = getSystemService(NotificationManager::class.java)
            notificationManager.createNotificationChannel(channel)
        }
    }
    
    private fun createNotification(): Notification {
        val intent = Intent(this, MainActivity::class.java)
        val pendingIntent = PendingIntent.getActivity(
            this,
            0,
            intent,
            PendingIntent.FLAG_IMMUTABLE
        )
        
        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle("FitScroll Active")
            .setContentText("Monitoring Instagram usage")
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentIntent(pendingIntent)
            .setOngoing(true)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .build()
    }
}
```

---

## 8. UI/UX Specifications

### 8.1 Color Scheme

| Element | Color | Hex Code |
|---------|-------|----------|
| Primary | Blue | #2196F3 |
| Secondary | Green | #4CAF50 |
| Accent | Orange | #FF9800 |
| Error/Block | Red | #F44336 |
| Background | White | #FFFFFF |
| Surface | Light Gray | #F5F5F5 |
| Text Primary | Dark Gray | #212121 |
| Text Secondary | Medium Gray | #757575 |

### 8.2 Typography

| Style | Font | Size | Weight |
|-------|------|------|--------|
| Heading 1 | Roboto | 32sp | Bold |
| Heading 2 | Roboto | 24sp | Bold |
| Body | Roboto | 16sp | Regular |
| Button | Roboto | 16sp | Medium |
| Caption | Roboto | 14sp | Regular |
| Counter | Roboto | 120sp | Bold |

### 8.3 Screen Specifications

#### 8.3.1 Welcome Screen
**Purpose:** First screen shown to new users

**Elements:**
- App logo/icon (large, centered)
- App name "FitScroll"
- Tagline: "Earn Your Scroll Time"
- Brief 3-point explanation:
  - 💪 Do pushups to earn time
  - 📱 Use Instagram with your earned time
  - 🚫 Get blocked when time runs out
- "Get Started" button (primary, full-width)

**Dimensions:**
- Logo: 150x150dp
- Tagline: 24sp
- Button: 48dp height, 16dp margin

#### 8.3.2 Permissions Screen
**Purpose:** Request all necessary permissions

**Layout:**
```
[App Bar: "Setup Required"]

[Permission Card 1: Camera]
  📷 Icon
  Title: "Camera Access"
  Description: "Required to detect and count your pushups"
  Status: [✓ Granted] or [Request Button]

[Permission Card 2: Display Over Apps]
  🖼️ Icon
  Title: "Display Over Other Apps"
  Description: "Show block screen when time runs out"
  Status: [Open Settings Button]

[Permission Card 3: Usage Access]
  📊 Icon
  Title: "Usage Access"
  Description: "Track when Instagram is being used"
  Status: [Open Settings Button]

[Permission Card 4: Notifications]
  🔔 Icon
  Title: "Notifications"
  Description: "Show time remaining updates"
  Status: [✓ Granted] or [Request Button]

[Permission Card 5: Background Running]
  ⚡ Icon
  Title: "Battery Optimization"
  Description: "Keep monitoring service active"
  Status: [Open Settings Button]

[Bottom Button: "Continue" (enabled only when all granted)]
```

**Card Style:**
- Background: White with subtle shadow
- Padding: 16dp
- Margin: 8dp vertical
- Corner radius: 12dp

#### 8.3.3 Setup Screen
**Purpose:** Configure initial settings

**Elements:**
- "Daily Instagram Time Limit" heading
- Slider (0-180 minutes)
  - Labels: "0 min" to "3 hours"
  - Current value displayed prominently
  - Default: 30 minutes
- "This is how much time you'll get each day at midnight"
- "Start Using FitScroll" button

#### 8.3.4 Dashboard Screen
**Purpose:** Main screen showing current status

**Layout:**
```
┌─────────────────────────────────────┐
│  FitScroll           [⚙️ Settings]  │
├─────────────────────────────────────┤
│                                     │
│  ⏰ TIME REMAINING TODAY            │
│                                     │
│         25 minutes                  │
│         [Large, bold]               │
│                                     │
│  ━━━━━━━━━━━━━━━━━━━━━━━━━━       │
│  [Progress bar: used vs remaining]  │
│  Used: 5m | Limit: 30m              │
│                                     │
├─────────────────────────────────────┤
│                                     │
│  📊 TODAY'S STATS                   │
│                                     │
│  ┌───────────────┬───────────────┐ │
│  │ 💪 Pushups    │ ⏱️ Time Earned │ │
│  │    15         │    30 mins    │ │
│  └───────────────┴───────────────┘ │
│                                     │
│  ┌─────────────────────────────┐   │
│  │ 📱 Instagram Used: 5 mins   │   │
│  └─────────────────────────────┘   │
│                                     │
├─────────────────────────────────────┤
│                                     │
│  ┌─────────────────────────────┐   │
│  │  💪 DO PUSHUPS NOW          │   │
│  │  [Primary button, large]    │   │
│  └─────────────────────────────┘   │
│                                     │
│  Instagram Status:                  │
│  ✅ Available (25 mins left)        │
│  or                                 │
│  🚫 Blocked (Do pushups!)           │
│                                     │
└─────────────────────────────────────┘
```

**Dimensions:**
- Time display: 48sp, bold
- Progress bar: 8dp height
- Stat cards: 100dp height each
- Button: 56dp height
- Margins: 16dp around screen, 8dp between elements

#### 8.3.5 Exercise Screen
**Purpose:** Camera view for pushup detection

**Layout:**
```
[Full-screen camera preview]

[Overlay Elements:]

Top Center:
  Counter: "15" (120sp, white, bold shadow)
  Label: "PUSHUPS" (24sp, white)
  Earned: "15 pushups = 30 minutes" (18sp, green)

Middle (optional):
  Pose skeleton overlay (green lines)

Bottom Center (150dp from bottom):
  Stage indicator pill
  Background: Orange (up) or Green (down)
  Text: "UP" or "DOWN"
  Padding: 20x10dp
  Rounded: 20dp

Bottom (50dp from bottom):
  "DONE" button
  Style: Elevated, blue
  Size: 50x15dp padding
  Text: 20sp, white
```

**Feedback:**
- Haptic vibration on each successful pushup
- Brief green flash animation on count increment
- Sound effect (optional, user setting)

#### 8.3.6 Block Overlay Screen
**Purpose:** Shown when Instagram time runs out

**Layout:**
```
┌─────────────────────────────────────┐
│                                     │
│                                     │
│          🚫                         │
│      [100x100dp icon]               │
│                                     │
│    You've Reached Your              │
│       Daily Limit!                  │
│    [32sp, bold, centered]           │
│                                     │
│  ────────────────────────────────   │
│                                     │
│  ┌─────────────────────────────┐   │
│  │  💪 DO PUSHUPS TO UNLOCK    │   │
│  │     (Earn Time Now)         │   │
│  │  [Primary button, green]    │   │
│  └─────────────────────────────┘   │
│                                     │
│  ┌─────────────────────────────┐   │
│  │  ⏰ COME BACK TOMORROW      │   │
│  │   (Resets at Midnight)      │   │
│  │  [Secondary button, gray]   │   │
│  └─────────────────────────────┘   │
│                                     │
│  ────────────────────────────────   │
│                                     │
│  Today you earned:                  │
│  💪 15 pushups = ⏱️ 30 mins         │
│  Great work! 🎉                     │
│                                     │
│                                     │
└─────────────────────────────────────┘
```

**Behavior:**
- Fullscreen overlay
- Semi-transparent black background (85% opacity)
- White content card in center
- Back button disabled
- Tapping outside does nothing
- Can only dismiss via button actions

#### 8.3.7 Settings Screen
**Purpose:** Configure app preferences

**Layout:**
```
[App Bar: "Settings" with back button]

[Section: Instagram Time]
  Daily Time Limit
  Slider: 0 - 180 minutes
  Current: "30 minutes"

  Exchange Rate
  Slider: 1 - 5 minutes per pushup
  Current: "1 pushup = 2 minutes"

  Reset Time
  Dropdown: "Midnight (00:00)"

[Section: Statistics]
  Today's Progress
  - Time Remaining: 25 mins
  - Pushups Done: 15
  - Time Earned: 30 mins
  - Instagram Used: 5 mins
  
  [Reset Stats Button] (for testing)

[Section: Permissions]
  ✅ Camera - Granted
  ✅ Display Over Apps - Granted
  ✅ Usage Access - Granted
  ✅ Notifications - Granted
  ✅ Background Running - Granted
  
  [Recheck All Permissions Button]

[Section: About]
  App Version: 1.0.0
  [Terms of Service]
  [Privacy Policy]
```

### 8.4 Animation & Transitions

| Transition | Duration | Curve |
|------------|----------|-------|
| Screen navigation | 300ms | easeInOut |
| Button press | 100ms | ease |
| Counter increment | 200ms | bounceIn |
| Progress bar update | 500ms | ease |
| Overlay appear | 250ms | fadeIn |

### 8.5 Accessibility

**Requirements:**
- All interactive elements minimum 48x48dp tap target
- Color contrast ratio minimum 4.5:1 for text
- All icons have text labels
- Support for screen readers (TalkBack)
- Support for large text sizes (up to 200%)
- No information conveyed by color alone

---

## 9. Testing Requirements

### 9.1 Unit Tests

**Time Bank Manager Tests:**
- [ ] Test adding time correctly adds minutes
- [ ] Test deducting seconds works properly
- [ ] Test balance cannot go negative
- [ ] Test daily reset occurs at midnight
- [ ] Test daily limit setting persists

**Pushup Detector Tests:**
- [ ] Test angle calculation is accurate
- [ ] Test pushup counting logic (up -> down transition)
- [ ] Test minimum interval between reps
- [ ] Test reset functionality

**Instagram Monitor Tests:**
- [ ] Test Instagram detection works
- [ ] Test other apps are ignored
- [ ] Test time deduction happens every second
- [ ] Test monitoring stops when Instagram closes

### 9.2 Integration Tests

- [ ] Test full flow: open app -> grant permissions -> configure settings
- [ ] Test earning time: open camera -> do pushups -> time added
- [ ] Test using time: open Instagram -> time deducts -> balance updates
- [ ] Test blocking: time reaches 0 -> overlay shows -> can't access Instagram
- [ ] Test notification updates in real-time
- [ ] Test app survives phone restart (if service enabled)

### 9.3 UI Tests

- [ ] Test all screens render correctly
- [ ] Test navigation between screens works
- [ ] Test buttons are clickable and responsive
- [ ] Test forms validate input correctly
- [ ] Test camera preview shows correctly
- [ ] Test overlay appears over Instagram

### 9.4 Performance Tests

- [ ] Camera processing maintains 15+ FPS
- [ ] Background service uses <5% CPU when idle
- [ ] Background service uses <10% CPU during active monitoring
- [ ] Battery drain <5% per hour
- [ ] App memory usage <150MB
- [ ] Notification updates don't cause lag

### 9.5 Edge Case Tests

**Scenarios to test:**
- [ ] Phone goes to sleep during Instagram usage
- [ ] Phone restarts during Instagram usage
- [ ] User force-closes FitScroll app
- [ ] User clears app data
- [ ] User revokes permissions while app is running
- [ ] Instagram is uninstalled
- [ ] User installs Instagram after FitScroll
- [ ] Multiple quick switches between Instagram and other apps
- [ ] User changes phone time/timezone
- [ ] Low battery mode enabled
- [ ] Airplane mode enabled
- [ ] Camera is being used by another app

### 9.6 User Acceptance Testing

**Test with real users:**
- [ ] Can complete onboarding without confusion
- [ ] Understands how to earn time
- [ ] Understands how to use time
- [ ] Block screen is effective (doesn't find workarounds easily)
- [ ] Pushup detection is accurate for different body types
- [ ] Notification is helpful, not annoying
- [ ] Overall experience is motivating, not frustrating

---

## 10. Success Metrics

### 10.1 Technical Metrics

| Metric | Target | Measurement Method |
|--------|--------|-------------------|
| Pushup Detection Accuracy | >90% | Manual verification during testing |
| App Crash Rate | <1% | Firebase Crashlytics |
| Background Service Uptime | >95% | Log service restarts |
| Battery Drain | <5% per hour | Android Battery Historian |
| Response Time (Camera open) | <1 second | Performance profiling |
| Notification Update Frequency | Every 1 second | Timer verification |

### 10.2 User Behavior Metrics

| Metric | Target | Purpose |
|--------|--------|---------|
| Daily Active Usage | 100% (solo user) | Ensure app is used daily |
| Average Pushups Per Day | 20+ | Track fitness improvement |
| Instagram Usage Reduction | 50% decrease | Measure effectiveness |
| Days of Consistent Use | 30+ days | Validate habit formation |
| Block Screen Encounters | 5+ per day | Confirm enforcement works |

### 10.3 Quality Metrics

| Metric | Target |
|--------|--------|
| Permission Grant Rate | 100% (required for function) |
| Onboarding Completion Rate | 100% |
| Settings Changed | 2+ times in first week |
| App Uninstall Rate | 0% (solo use) |

---

## 11. Development Timeline

### Phase 1: Foundation (Week 1)
**Estimated Time:** 5-7 days

**Tasks:**
- [ ] Set up Flutter project structure
- [ ] Configure Android manifest and permissions
- [ ] Implement permission request flow
- [ ] Create basic UI screens (wireframes)
- [ ] Set up SharedPreferences for data storage
- [ ] Implement Time Bank Manager
- [ ] Create basic navigation

**Deliverable:** App launches, requests permissions, basic navigation works

### Phase 2: Core Features (Week 2)
**Estimated Time:** 5-7 days

**Tasks:**
- [ ] Implement Instagram Monitor service
- [ ] Integrate ML Kit Pose Detection
- [ ] Build Exercise Screen with camera
- [ ] Implement Pushup Detector logic
- [ ] Create persistent notification service
- [ ] Build Dashboard with real-time updates
- [ ] Implement time deduction logic

**Deliverable:** Can track Instagram usage, count pushups, earn time

### Phase 3: Blocking & Polish (Week 3)
**Estimated Time:** 5-7 days

**Tasks:**
- [ ] Implement block overlay functionality
- [ ] Create Block Overlay Screen UI
- [ ] Test overlay appears over Instagram
- [ ] Build Settings Screen
- [ ] Implement daily reset logic (WorkManager)
- [ ] Add statistics tracking
- [ ] Polish UI/UX across all screens
- [ ] Add animations and feedback

**Deliverable:** Full feature-complete MVP

### Phase 4: Testing & Refinement (Week 4)
**Estimated Time:** 3-5 days

**Tasks:**
- [ ] Comprehensive testing (all test cases)
- [ ] Fix bugs and edge cases
- [ ] Performance optimization
- [ ] Battery usage optimization
- [ ] Documentation (user guide, code comments)
- [ ] Prepare for deployment

**Deliverable:** Production-ready app for personal use

### Total Timeline: 3-4 weeks

---

## 12. Appendix

### 12.1 Glossary

| Term | Definition |
|------|------------|
| Time Bank | The amount of Instagram time user currently has available |
| Exchange Rate | How many minutes earned per pushup (default: 2 minutes) |
| Daily Limit | Maximum time allocated at midnight reset |
| Stage | Current state of pushup (up or down) |
| Rep | One complete pushup repetition |
| Overlay | Fullscreen blocking interface shown over Instagram |
| Foreground Service | Android service that runs continuously in background |

### 12.2 Common Issues & Solutions

**Issue:** Pushup not detected
**Solution:** 
- Ensure proper lighting
- Position phone to capture full upper body
- Perform complete range of motion (arms extended > 160°, bent < 90°)

**Issue:** Service stops working
**Solution:**
- Check battery optimization settings
- Ensure "Display over other apps" permission is granted
- Restart the app

**Issue:** Notification not updating
**Solution:**
- Check notification permissions
- Ensure notification channel is not disabled in system settings

**Issue:** Instagram not being blocked
**Solution:**
- Verify "Display over other apps" permission
- Check if Instagram package name is correct
- Ensure service is running (check notification)

### 12.3 Future Enhancement Ideas

**Version 1.1:**
- Multiple social media apps (TikTok, Twitter, YouTube)
- Form quality detection (deeper pushups = bonus time)
- Weekly statistics and trends
- Achievement badges

**Version 1.2:**
- Multiple exercise types (squats, planks, jumping jacks)
- Custom exchange rates per app
- Scheduled time windows (stricter during work hours)
- Export statistics to CSV

**Version 2.0:**
- iOS support (limited functionality)
- Cloud sync across devices
- Social features (friend challenges, leaderboards)
- Premium features (advanced analytics, AI coaching)

### 12.4 Technical Debt & Known Limitations

**Current Limitations:**
1. **Android Only:** iOS has fundamental restrictions preventing app blocking
2. **Single App Monitoring:** Only tracks Instagram, not multiple apps
3. **Basic Form Detection:** Doesn't verify proper pushup form quality
4. **No Cloud Backup:** All data stored locally only
5. **Limited Anti-Gaming:** Users could potentially cheat with videos/images

**Planned Technical Improvements:**
- Refactor service architecture for better reliability
- Implement proper dependency injection
- Add comprehensive error logging
- Create automated testing suite
- Optimize ML Kit processing for better battery life

### 12.5 Compliance & Privacy

**Data Collection:**
- App usage statistics (Instagram open/close times)
- Exercise data (pushup counts, timestamps)
- Settings preferences

**Data Storage:**
- All data stored locally on device only
- No data transmitted to external servers
- No personal identifiable information collected
- No analytics or tracking

**Permissions Justification:**
- Camera: Required for pose detection during exercise
- Display Over Apps: Required to show blocking overlay
- Usage Access: Required to monitor Instagram usage
- Notifications: Required to show time remaining
- Background Running: Required for continuous monitoring

### 12.6 Support & Maintenance

**For Personal Use:**
- Self-maintained and updated as needed
- Bug fixes addressed immediately
- Feature additions based on personal needs

**If Released Publicly:**
- User support via email/GitHub issues
- Regular updates for Android OS compatibility
- Security patches as needed
- Feature requests considered from user feedback

### 12.7 Build & Deployment

**Debug Build:**
```bash
flutter build apk --debug
```

**Release Build:**
```bash
flutter build apk --release
# or
flutter build appbundle --release
```

**Installation on Device:**
```bash
flutter install
# or
adb install app-release.apk
```

**Signing Configuration:**
```gradle
// android/app/build.gradle
signingConfigs {
    release {
        storeFile file("keystore.jks")
        storePassword System.getenv("KEYSTORE_PASSWORD")
        keyAlias System.getenv("KEY_ALIAS")
        keyPassword System.getenv("KEY_PASSWORD")
    }
}
```

### 12.8 Resources & References

**Official Documentation:**
- Flutter: https://flutter.dev/docs
- ML Kit Pose Detection: https://developers.google.com/ml-kit/vision/pose-detection
- Android Foreground Services: https://developer.android.com/guide/components/foreground-services
- Android UsageStatsManager: https://developer.android.com/reference/android/app/usage/UsageStatsManager

**Key Packages:**
- google_mlkit_pose_detection: https://pub.dev/packages/google_mlkit_pose_detection
- camera: https://pub.dev/packages/camera
- usage_stats: https://pub.dev/packages/usage_stats
- flutter_local_notifications: https://pub.dev/packages/flutter_local_notifications

