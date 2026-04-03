# 📋 PROBLEM STATEMENT - App Usage Tracking Not Working

**Date:** March 29, 2026  
**Project:** RepScroll Flutter App  
**Issue:** Cannot detect foreground app without Accessibility Service  

---

## **1. THE CORE PROBLEM**

The app needs to detect in real-time which app is in the foreground (e.g., Instagram, TikTok) to block it when the user runs out of time. However:

❌ **Current implementation using `UsageStats.queryEvents()` is NOT detecting apps**  
❌ **App cannot track when users open blocked apps**  
❌ **No overlay appears when time = 0**

---

## **2. WHAT WE'RE TRYING TO ACHIEVE**

### **Goal:**
Track foreground app in real-time WITHOUT Accessibility Service permission (like competing apps on Play Store do).

### **Required Behavior:**
1. User grants "Usage Access" permission
2. App detects when Instagram/TikTok opens (within <2 seconds)
3. If time > 0: Deduct 1 second per second
4. If time = 0: Show blocking overlay immediately

---

## **3. CURRENT IMPLEMENTATION (NOT WORKING)**

### **File:** `lib/services/app_usage_tracker.dart`

**Approach Used:**
```dart
// Polling every 500ms for UsageEvents
final usageEvents = await UsageStats.queryEvents(twoSecondsAgo, now);

for (final event in usageEvents) {
  if (event.eventType == '11') { // EVENT_MOVE_TO_FOREGROUND
    foregroundApp = event.packageName;
  }
}
```

**What's Happening:**
- ✅ Permission granted (Usage Access = ON)
- ✅ Code compiles successfully
- ❌ `usageEvents` returns empty list OR doesn't contain eventType '11'
- ❌ Foreground app never detected
- ❌ No blocking triggered

---

## **4. TEST RESULTS**

### **Test Setup:**
- Android device with Usage Access permission granted
- Instagram added to blocked apps list
- 5 minutes added to time bank
- Open Instagram for 10 seconds

### **Expected Logs:**
```
[AppUsageTracker] Started with UsageEvents (EVENT-DRIVEN)
[AppUsageTracker] FOREGROUND APP: com.instagram.android
[TimeBank] Deducted 1 second, remaining: 299
```

### **Actual Logs:**
```
[AppUsageTracker] Started with UsageEvents (EVENT-DRIVEN)
[SILENT - no app detection]
```

---

## **5. WHAT'S BEEN TRIED**

### **Attempt 1: queryUsageStats() (FAILED)**
```dart
final stats = await UsageStats.queryUsageStats(start, end);
// Problem: Returns aggregated data, not real-time events
// Accuracy: 60-70%, Detection delay: 2-5 seconds
```

### **Attempt 2: queryEvents() with wrong syntax (FAILED)**
```dart
final events = await UsageStats.queryUsageEvents(...); // Compilation error
// Problem: Method doesn't exist
```

### **Attempt 3: queryEvents() with correct syntax (CURRENT - STILL NOT WORKING)**
```dart
final events = await UsageStats.queryEvents(start, end);
// Compiles but returns empty or no eventType '11'
// Problem: Still not detecting apps
```

---

## **6. TECHNICAL DETAILS**

### **Environment:**
- Flutter: 3.24
- Dart: 3.0+
- Android API: 26+ (target)
- Package: `usage_stats: ^1.3.0`
- Device: Android (various versions)

### **Permissions Granted:**
- ✅ PACKAGE_USAGE_STATS (Usage Access)
- ✅ SYSTEM_ALERT_WINDOW (Display Over Apps)
- ✅ POST_NOTIFICATIONS
- ✅ CAMERA

### **Code Location:**
```
c:\Users\l\Documents\Dev\Personal\fitscroll\flutter_application_1\
├── lib\services\app_usage_tracker.dart (lines 60-110)
├── lib\services\app_usage_monitor.dart
└── pubspec.yaml (line 28: usage_stats: ^1.3.0)
```

---

## **7. KNOWN CONSTRAINTS**

### **Must Use:**
- UsageStats API (no Accessibility Service)
- Flutter/Dart implementation
- Works on Android 5.0+ (API 21+)
- No root required

### **Cannot Use:**
- ❌ Accessibility Service (Play Store rejection risk)
- ❌ GET_TASKS (deprecated since API 21)
- ❌ Root-only methods

---

## **8. COMPETING APPS DO THIS SUCCESSFULLY**

These apps on Google Play Store do the SAME thing WITHOUT Accessibility Service:

✅ **Google Digital Wellbeing**  
✅ **Stay Focused**  
✅ **AppBlock**  
✅ **Freedom**  
✅ **Forest**

**They all use:** UsageStats API with EVENT_MOVE_TO_FOREGROUND detection

---

## **9. WHAT WE NEED**

### **Deliverable:**
Working code that detects foreground app in real-time using UsageStats API.

### **Requirements:**
1. ✅ Detects app switch within <2 seconds
2. ✅ Works consistently (95%+ accuracy)
3. ✅ No Accessibility Service needed
4. ✅ Compatible with Android 5.0-14
5. ✅ Uses `usage_stats` Flutter package OR native method channel

### **Acceptance Criteria:**
```gherkin
Given Usage Access permission is granted
When user opens Instagram
Then app should detect "com.instagram.android" within 1 second
And deduct time if balance > 0
And show overlay if balance = 0
```

---

## **10. FILES FOR REFERENCE**

### **Current Implementation:**
- [`lib/services/app_usage_tracker.dart`](./lib/services/app_usage_tracker.dart) - Main tracking logic
- [`lib/services/app_usage_monitor.dart`](./lib/services/app_usage_monitor.dart) - Monitor coordinator
- [`lib/services/permission_service.dart`](./lib/services/permission_service.dart) - Permission handling

### **Documentation:**
- [`REAL_SOLUTION_USAGE_EVENTS.md`](./REAL_SOLUTION_USAGE_EVENTS.md) - Theory
- [`CORRECTED_IMPLEMENTATION.md`](./CORRECTED_IMPLEMENTATION.md) - Syntax reference
- [`FIX_SUMMARY.md`](./FIX_SUMMARY.md) - Quick summary

---

## **11. SPECIFIC QUESTIONS FOR DEVELOPER**

### **Q1: Event Type Constant**
What is the CORRECT constant value for EVENT_MOVE_TO_FOREGROUND?
- Is it `11` (int)?
- Is it `'11'` (String)?
- Is it something else?

### **Q2: Query Method**
Which method actually works?
- `UsageStats.queryEvents(start, end)`?
- `UsageStats.queryUsageStats(start, end)` with different filtering?
- Native Android `UsageStatsManager` via method channel?

### **Q3: Time Window**
What's the optimal query window?
- Last 1 second?
- Last 2 seconds?
- Last 5 seconds?

### **Q4: Alternative Approach**
If `usage_stats` package doesn't work, how to implement native method channel to access Android's `UsageStatsManager` directly?

---

## **12. DEBUGGING INFO NEEDED**

To help diagnose, please provide:

### **Log Output:**
```bash
adb logcat | grep -i usage
adb logcat | grep AppUsageTracker
```

### **Permission Check:**
```dart
final granted = await UsageStats.isPermissionGranted();
print('Usage Access granted: $granted');
```

### **Event Data:**
```dart
final events = await UsageStats.queryEvents(start, end);
print('Total events: ${events.length}');
for (var e in events) {
  print('Event: type=${e.eventType}, pkg=${e.packageName}, time=${e.timeStamp}');
}
```

---

## **13. SUCCESS METRICS**

Solution will be considered successful when:

| Metric | Current | Target |
|--------|---------|--------|
| Detection Rate | 0% | 95%+ |
| Detection Delay | N/A | <2 seconds |
| False Positives | N/A | <5% |
| Battery Impact | Low | <5%/day |
| Play Store Safe | Yes | Yes |

---

## **14. CONTACT/CONTEXT**

This is for a Flutter app called **RepScroll** that:
- Forces users to do pushups to earn screen time
- Blocks social media apps when time runs out
- Needs to track which app is currently in foreground
- Must pass Google Play Store review (no Accessibility Service)

---

## **15. IMMEDIATE NEXT STEP**

**Developer should:**
1. Review current implementation in `app_usage_tracker.dart`
2. Identify why `queryEvents()` isn't returning eventType '11'
3. Provide working code snippet OR
4. Implement native method channel approach

---

**Last Updated:** March 29, 2026  
**Status:** BLOCKED - Need Expert Help  
**Priority:** CRITICAL

---

## **APPENDIX A: Complete Code Snippet (Current)**

```dart
import 'package:usage_stats/usage_stats.dart';

static Future<void> _checkForegroundApp() async {
  try {
    final now = DateTime.now();
    final twoSecondsAgo = now.subtract(const Duration(seconds: 2));
    
    // This returns events but none have eventType '11'
    final usageEvents = await UsageStats.queryEvents(
      twoSecondsAgo,
      now,
    );
    
    print('Found ${usageEvents.length} events');
    
    String? foregroundApp;
    int latestTime = 0;
    
    for (final event in usageEvents) {
      print('Event: type=${event.eventType}, pkg=${event.packageName}');
      
      // Looking for eventType == '11' but never found
      if (eventType == '11' && pkgName != null && timeStamp != null) {
        final time = int.tryParse(timeStamp) ?? 0;
        if (time > latestTime) {
          latestTime = time;
          foregroundApp = pkgName;
        }
      }
    }
    
    if (foregroundApp != null) {
      print('Foreground app: $foregroundApp');
      await _handleAppSwitch(foregroundApp);
    }
  } catch (e) {
    print('Error: $e');
  }
}
```

---

## **APPENDIX B: Package Info**

**Package:** `usage_stats`  
**Version:** `^1.3.0`  
**Pub.dev:** https://pub.dev/packages/usage_stats  
**Example:** https://pub.dev/packages/usage_stats/example

**Available Methods:**
```dart
UsageStats.queryUsageStats(DateTime start, DateTime end)
UsageStats.queryEvents(DateTime start, DateTime end)
UsageStats.queryNetworkUsageStats(DateTime start, DateTime end, {networkType})
UsageStats.grantUsagePermission()
```

**EventUsageInfo Properties:**
```dart
class EventUsageInfo {
  String? packageName;
  String? timeStamp;
  String? eventType;
  String? className;
}
```

---

**END OF PROBLEM STATEMENT**
