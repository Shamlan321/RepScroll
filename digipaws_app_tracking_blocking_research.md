# DigiPaws App Tracking and Blocking Technical Documentation

## Executive Summary

DigiPaws is an Android application that implements a sophisticated app tracking and blocking system using Android's Accessibility Services API. The app monitors user app usage, detects when users open specific applications, and provides various blocking mechanisms including immediate blocking, warning dialogs, and usage tracking with real-time overlays.

## System Architecture Overview

![Service Architecture](digipaws_service_architecture.png)

The system consists of multiple accessibility services working together:

1. **AppBlockerService** - Main service for blocking applications
2. **UsageTrackingService** - Tracks app usage and screen time metrics
3. **ViewBlockerService** - Blocks specific UI components (reels/videos)
4. **KeywordBlockerService** - Blocks content based on keywords
5. **GeneralFeaturesService** - Additional utility features

All services extend **BaseBlockingService** which provides common functionality and utilities.

## App Opening Detection Mechanism

### Core Detection Process

The app detects when other applications are opened through Android's Accessibility Events system:

1. **Event Registration**: Services register for specific accessibility event types in XML configuration files:

- `AppBlockerService` listens for `TYPE_WINDOW_STATE_CHANGED` events
- `UsageTrackingService` listens for `TYPE_WINDOW_CONTENT_CHANGED` and `TYPE_VIEW_SCROLLED` events

2. **Event Monitoring**: When a user switches apps, Android fires accessibility events that DigiPaws captures.
3. **Package Name Extraction**: Each event contains the package name of the newly opened application, which DigiPaws extracts for processing.

### Implementation Details

**AppBlockerService.kt:63-76**

```kotlin
override fun onAccessibilityEvent(event: AccessibilityEvent?) {
    val packageName = event?.packageName.toString()
    if (lastPackage == packageName || packageName == getPackageName()) return

    lastPackage = packageName
    Log.d("AppBlockerService", "Switched to app $packageName")

    val focusModeResult = focusModeBlocker.doesAppNeedToBeBlocked(packageName)
    if (focusModeResult.isBlocked) {
        handleFocusModeBlockerResult(focusModeResult)
        return
    }
    handleAppBlockerResult(appBlocker.doesAppNeedToBeBlocked(packageName), packageName)
}
```

**Key Detection Features:**

- **Debouncing**: Prevents repetitive processing for the same app using `lastPackage` comparison
- **Self-exclusion**: Ignores events from DigiPaws itself using `getPackageName()` check
- **Real-time processing**: Immediate detection and response to app switches

### Configuration Files

**app\_blocker\_service\_config.xml**

```xml
<accessibility-service xmlns:android="http://schemas.android.com/apk/res/android"
    android:accessibilityEventTypes="typeWindowStateChanged"
    android:accessibilityFeedbackType="feedbackGeneric"
    android:accessibilityFlags="flagDefault"
    android:canRetrieveWindowContent="true"
    android:description="@string/accessibility_permission_app_blocker"
    android:label="App Blocker" />
```

## Blocking Mechanisms

### Blocking Decision Logic

The app uses a sophisticated three-layer blocking decision process:

**AppBlocker.kt:25-53**

1. **Cooldown Check**: First checks if the app is in a temporary cooldown period
2. **Cheat Hours Check**: Then checks if current time falls within allowed "cheat hours"
3. **Blocked List Check**: Finally checks if the app is in the user-configured blocked apps list

### Blocking Actions

Once an app is determined to be blocked, DigiPaws has two blocking modes:

#### 1. Immediate Blocking

- **Method**: `performGlobalAction(GLOBAL_ACTION_HOME)`
- **Effect**: Immediately returns user to device home screen
- **Implementation**: `BaseBlockingService.kt:36-41`

#### 2. Warning Dialog Blocking

- **Process**:

1. Returns to home screen
2. Shows `WarningActivity` with blocking information
3. Provides user with options to proceed or wait

**AppBlockerService.kt:92-104**

```kotlin
if (appBlockerWarning.isWarningDialogHidden) {
    pressHome()
    return
}

pressHome()
Thread.sleep(300)
val dialogIntent = Intent(this, WarningActivity::class.java)
dialogIntent.setFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TASK)
dialogIntent.putExtra("mode", Constants.WARNING_SCREEN_MODE_APP_BLOCKER)
dialogIntent.putExtra("result_id", packageName)
startActivity(dialogIntent)
```

### Blocking Flow Sequence

![App Blocking Flow](app_blocking_flow.png)

## Usage Tracking System

### Screen Time Tracking

The `UsageTrackingService` implements comprehensive usage analytics:

1. **Screen State Monitoring**: Uses broadcast receivers to track screen on/off events
2. **Accumulated Time Calculation**: Maintains total screen time across sessions
3. **Real-time Display**: Shows elapsed time via overlay system

**UsageTrackingService.kt:181-228**

```kotlin
private fun handleScreenOn() {
    isScreenOn = true
    screenOnTime = System.currentTimeMillis()
    startTimeTracking()
    Log.d(TAG, "Screen ON - Continuing from: ${formatElapsedTime(accumulatedTime)}")
}

private fun formatElapsedTime(milliseconds: Long): String {
    val hours = TimeUnit.MILLISECONDS.toHours(milliseconds)
    val minutes = TimeUnit.MILLISECONDS.toMinutes(milliseconds) % 60
    val seconds = TimeUnit.MILLISECONDS.toSeconds(milliseconds) % 60
    return String.format("%02d:%02d:%02d", hours, minutes, seconds)
}
```

### Content-Specific Tracking

**Reel/Video Counting**:

- Detects scroll events in social media apps (TikTok, Instagram, YouTube, Facebook)
- Counts individual video views based on scroll patterns
- Uses app-specific thresholds to determine actual video changes

**UsageTrackingService.kt:379-409**

```kotlin
private fun handleScrollEvent(packageName: String) {
    if (++userYSwipeEventCounter > (MIN_SCROLL_THRESHOLD[packageName]!!)) {
        isScrollInProgress = true
        userYSwipeEventCounter = 0

        val date = TimeTools.getCurrentDate()
        val newCount = (reelCountData[date] ?: 0) + 1
        reelCountData[date] = newCount
        usageStatOverlayManager.reelsScrolledThisSession = newCount

        trackAttentionSpan()
        // ...
    }
}
```

## Permission Requirements

### Critical System Permissions

**AndroidManifest.xml permissions analysis:**

1. **Accessibility Service Permission** (Implicit)

- **Permission**: `android.permission.BIND_ACCESSIBILITY_SERVICE`
- **Purpose**: Required to run any accessibility service
- **User Action**: Must be manually enabled in Accessibility settings
- **Risk Level**: High - grants extensive system access

2. **System Overlay Permission**

- **Permission**: `android.permission.SYSTEM_ALERT_WINDOW`
- **Purpose**: Display warning dialogs and usage overlays over other apps
- **User Action**: Must be manually enabled in "Draw over other apps" settings
- **Risk Level**: Medium-High - allows UI interference with other apps

3. **Usage Statistics Permission**

- **Permission**: `android.permission.PACKAGE_USAGE_STATS`
- **Purpose**: Access detailed app usage data and statistics
- **User Action**: Must be manually enabled in Usage Access settings
- **Risk Level**: Medium - provides app usage insights

4. **Package Query Permission**

- **Permission**: `android.permission.QUERY_ALL_PACKAGES`
- **Purpose**: Query all installed applications on device
- **User Action**: Granted at install time
- **Risk Level**: Low-Medium - app discovery capability

5. **Boot Completion Permission**

- **Permission**: `android.permission.RECEIVE_BOOT_COMPLETED`
- **Purpose**: Auto-start services after device reboot
- **User Action**: Granted at install time
- **Risk Level**: Low - persistence feature

6. **Battery Optimization Exemption**

- **Permission**: `android.permission.REQUEST_IGNORE_BATTERY_OPTIMIZATIONS`
- **Purpose**: Prevent system from killing background services
- **User Action**: Must be manually enabled in Battery settings
- **Risk Level**: Medium - background operation persistence

7. **Device Administrator** (Optional)

- **Permission**: `android.permission.BIND_DEVICE_ADMIN`
- **Purpose**: Enhanced device control capabilities
- **User Action**: Must be manually activated as Device Admin
- **Risk Level**: High - extensive system control

### Permission Dependencies

**Service Operation Dependencies:**

- **AppBlockerService**: Requires Accessibility + Overlay permissions
- **UsageTrackingService**: Requires Accessibility + Overlay + Usage Stats permissions
- **ViewBlockerService**: Requires Accessibility + Overlay permissions
- **Warning dialogs**: Require Overlay permission
- **Usage overlays**: Require Overlay + Usage Stats permissions

### User Consent Requirements

**Mandatory User Actions:**

1. **Enable Accessibility Service** (in System Settings → Accessibility)
2. **Grant Overlay Permission** (in System Settings → Apps → Special Access)
3. **Grant Usage Stats Permission** (in System Settings → Privacy → Usage Access)

**Optional User Actions:**

1. **Enable Device Administrator** (for enhanced features)
2. **Disable Battery Optimization** (for reliable background operation)

## Security Considerations

### Privacy Implications

The app has access to:

- **All app launches and switches** via accessibility events
- **Content of app screens** via window content access
- **Detailed usage statistics** via PACKAGE\_USAGE\_STATS
- **Ability to interfere with any app** via overlay and global actions

### Data Storage

**Local Storage Only:**

- All configuration and usage data stored locally using SharedPreferences
- No network communication detected in core tracking functionality
- User data remains on device

### Protection Mechanisms

**Built-in Safeguards:**

- Self-exclusion prevents monitoring of DigiPaws itself
- Debouncing prevents excessive processing
- Configurable warnings provide user choice
- Time-based limitations (cooldown, cheat hours) prevent permanent blocking

## Technical Implementation Patterns

### Service Communication

**Broadcast-based Updates:**

- Services use broadcast receivers for dynamic configuration updates
- Key actions: `INTENT_ACTION_REFRESH_APP_BLOCKER`, `INTENT_ACTION_REFRESH_FOCUS_MODE`
- Allows real-time configuration changes without service restart

**Shared Preferences Management:**

- Centralized configuration loading via `SavedPreferencesLoader`
- Persistent storage of blocked apps, cheat hours, usage data
- Cross-service data sharing

### Performance Optimizations

**Event Filtering:**

- Package name filtering to prevent self-monitoring
- Time-based debouncing to prevent rapid-fire processing
- App-specific scroll thresholds for accurate content tracking

**Resource Management:**

- Handler-based timing for scheduled operations
- Efficient cleanup of expired cooldown and cheat hour data
- Lazy initialization of overlay managers

## Conclusion

DigiPaws implements a comprehensive app tracking and blocking system using legitimate Android accessibility APIs for defensive purposes (digital wellness/parental control). The system demonstrates sophisticated understanding of Android's event system, permission model, and service architecture while maintaining user privacy through local-only data storage.

The multi-layered approach to blocking decisions, combined with real-time usage tracking and user-configurable warning systems, provides a flexible framework for digital wellbeing applications. The required permissions, while extensive, are typical for apps in this category and are necessary for the core functionality to operate effectively.