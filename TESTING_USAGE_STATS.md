# 🧪 Testing UsageStats Monitoring - Quick Guide

## **Issue You Reported**
> "When all other permissions are granted, the app cannot monitor if the selected apps the user opens"

This guide helps you verify that UsageStats monitoring is working correctly.

---

## **✅ Pre-Flight Checklist**

Before testing, ensure:

1. ✅ **Usage Access Permission Granted**
   - Go to Settings → Apps → RepScroll → Usage Access
   - Toggle ON "Allow usage access"

2. ✅ **Other Permissions Granted**
   - Camera ✓
   - Notifications ✓
   - Display Over Apps ✓

3. ✅ **Blocked Apps Selected**
   - In onboarding, you selected at least one app (e.g., Instagram)
   - Or go to Settings → Blocked Apps and add Instagram

---

## **🔍 How to Verify Monitoring is Working**

### **Method 1: Check Logs**

Run the app and watch the logs:

```bash
adb logcat | grep AppUsageTracker
```

**What you should see:**
```
[AppUsageTracker] Started with UsageStats polling
[AppUsageTracker] App switched to: com.instagram.android
[AppUsageMonitor] Blocked apps refresh skipped - using UsageStats directly
```

If you DON'T see these logs, monitoring isn't starting.

---

### **Method 2: Manual Test**

1. **Open RepScroll**
   - Complete onboarding
   - Grant all permissions including Usage Access

2. **Add Time Manually** (for testing)
   ```dart
   // In Dart console or by adding a debug button:
   await TimeBankManager.addMinutes(5);
   ```

3. **Open Instagram** (or your blocked app)
   - Use it for 10-15 seconds
   
4. **Return to RepScroll**
   - Check dashboard - time should have decreased
   
5. **Check Notification**
   - Persistent notification should show countdown

---

### **Method 3: Debug Mode Test**

Add this temporary debug code to see what's happening:

**File: `lib/screens/dashboard_screen.dart`**

Add a debug button:

```dart
// Add this temporarily in build method
ElevatedButton(
  onPressed: () async {
    // Check foreground app
    final stats = await UsageStats.queryUsageStats(
      DateTime.now().subtract(Duration(seconds: 2)),
      DateTime.now(),
    );
    
    print('Found ${stats.length} apps in last 2 seconds');
    for (var stat in stats) {
      print('Package: ${stat.packageName}, Time: ${stat.lastTimeUsed}');
    }
    
    // Check blocked apps list
    final blocked = await BlockedAppsService.getBlockedApps();
    print('Blocked apps: $blocked');
  },
  child: Text('DEBUG: Check Foreground App'),
),
```

Tap this button and check console output.

---

## **Common Issues & Fixes**

### **Issue 1: UsageStats Returns Empty List**

**Symptoms:**
- Logs show: "Found 0 apps in last 2 seconds"
- No apps detected when switching

**Causes:**
1. Usage Access permission NOT granted
2. Android version compatibility issue
3. Query interval too short

**Fix:**
```dart
// Try longer interval (last 5 seconds instead of 2)
final stats = await UsageStats.queryUsageStats(
  DateTime.now().subtract(Duration(seconds: 5)),
  DateTime.now(),
);
```

---

### **Issue 2: App Switching Not Detected**

**Symptoms:**
- Opens Instagram but no log message
- Foreground app doesn't update

**Check:**
1. Is `AppUsageTracker.start()` being called?
   - Should be called in `AppUsageMonitor.start()`
   
2. Is timer running?
   ```dart
   print('Timer running: ${_pollingTimer?.isActive ?? false}');
   ```

3. Are you checking too frequently?
   - Add debounce: Only log if app changed
   ```dart
   if (foregroundApp != _currentForegroundApp) {
     print('NEW APP: $foregroundApp');
   }
   ```

---

### **Issue 3: Overlay Shows But Monitoring Seems Off**

**Symptoms:**
- Overlay shows correctly when time = 0
- But time deduction seems wrong

**Check:**
1. Is time actually deducting?
   ```dart
   // Add logging in _handleAppSwitch
   if (isBlocked) {
     final balance = await TimeBankManager.getBalanceSeconds();
     print('Blocked app active, balance: $balance seconds');
   }
   ```

2. Is the correct app being detected as blocked?
   ```dart
   print('Checking if blocked: $packageName');
   print('Blocked apps list: $blockedApps');
   print('Is blocked: $isBlocked');
   ```

---

## **Quick Diagnostic Script**

Create a temporary test screen:

**File: `lib/screens/test_monitoring_screen.dart`**

```dart
import 'package:flutter/material.dart';
import 'package:usage_stats/usage_stats.dart';
import '../services/blocked_apps_service.dart';
import '../services/time_bank_manager.dart';

class TestMonitoringScreen extends StatefulWidget {
  const TestMonitoringScreen({super.key});

  @override
  State<TestMonitoringScreen> createState() => _TestMonitoringScreenState();
}

class _TestMonitoringScreenState extends State<TestMonitoringScreen> {
  String _lastApp = 'None detected';
  int _balance = 0;
  List<String> _blockedApps = [];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Monitoring Test')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Card(
              child: ListTile(
                title: const Text('Last Detected App'),
                subtitle: Text(_lastApp),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: ListTile(
                title: const Text('Time Balance'),
                subtitle: Text('$_balance seconds ($_balance minutes)'),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: ListTile(
                title: const Text('Blocked Apps'),
                subtitle: Text(_blockedApps.join(', ')),
              ),
            ),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: _checkForegroundApp,
              child: const Text('Check Now'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _checkForegroundApp() async {
    try {
      final now = DateTime.now();
      final twoSecondsAgo = now.subtract(const Duration(seconds: 2));
      
      final stats = await UsageStats.queryUsageStats(twoSecondsAgo, now);
      
      setState(() {
        _blockedApps = BlockedAppsService.getBlockedApps();
      });
      
      if (stats.isEmpty) {
        setState(() => _lastApp = 'No apps detected (check Usage Access permission!)');
        print('❌ UsageStats returned empty list');
        return;
      }
      
      // Find most recent
      String? foregroundApp;
      int latestTime = 0;
      
      for (final stat in stats) {
        final time = int.tryParse(stat.lastTimeUsed ?? '') ?? 0;
        if (time > latestTime) {
          latestTime = time;
          foregroundApp = stat.packageName;
        }
      }
      
      if (foregroundApp != null) {
        setState(() => _lastApp = foregroundApp);
        print('✅ Found foreground app: $foregroundApp');
        
        final balance = await TimeBankManager.getBalanceSeconds();
        setState(() => _balance = balance);
        
        final blocked = await BlockedAppsService.getBlockedApps();
        final isBlocked = blocked.contains(foregroundApp);
        print('Is blocked: $isBlocked');
      }
    } catch (e) {
      print('❌ Error: $e');
      setState(() => _lastApp = 'Error: $e');
    }
  }
}
```

Add route in `main.dart`:
```dart
'/test-monitoring': (context) => const TestMonitoringScreen(),
```

Navigate to it:
```dart
Navigator.pushNamed(context, '/test-monitoring');
```

---

## **Expected Behavior**

### **When Everything Works:**

1. **On Dashboard Load**
   ```
   [AppUsageMonitor] started with UsageStats polling
   [AppUsageTracker] Started with UsageStats polling
   ```

2. **When Opening Instagram**
   ```
   [AppUsageTracker] App switched to: com.instagram.android
   [AppUsageTracker] Checking if blocked: com.instagram.android
   [AppUsageTracker] Blocked app active, balance: 180 seconds
   ```

3. **Every Second While Using Instagram**
   ```
   [TimeBank] Deducted 1 second, remaining: 179
   ```

4. **When Time Reaches 0**
   ```
   [AppUsageTracker] No time left - showing overlay
   [AppUsageTracker] Overlay shown for: Instagram
   ```

---

## **If Still Not Working**

### **Nuclear Option: Full Diagnostic Mode**

Temporarily replace `app_usage_tracker.dart` polling logic with verbose logging:

```dart
static Future<void> _pollForegroundApp() async {
  print('🔍 POLLING STARTED');
  
  try {
    final now = DateTime.now();
    final twoSecondsAgo = now.subtract(const Duration(seconds: 2));
    
    print('📊 Querying UsageStats from ${twoSecondsAgo.toIso8601String()} to ${now.toIso8601String()}');
    
    final usageStats = await UsageStats.queryUsageStats(twoSecondsAgo, now);
    
    print('📊 Found ${usageStats.length} apps');
    
    if (usageStats.isEmpty) {
      print('⚠️ NO APPS FOUND - Check Usage Access permission!');
      return;
    }
    
    for (var stat in usageStats) {
      print('  📱 Package: ${stat.packageName}');
      print('  ⏰ Time: ${stat.lastTimeUsed} (${int.tryParse(stat.lastTimeUsed ?? '') ?? 0})');
    }
    
    // ... rest of logic with more logging
    
  } catch (e) {
    print('💥 ERROR: $e');
  }
}
```

---

## **Success Criteria**

✅ You see regular "App switched to" logs  
✅ Blocked app detection works  
✅ Time deducts when using blocked apps  
✅ Overlay shows when time = 0  
✅ Overlay hides when you earn more time  

If ALL of these work → **Monitoring is functioning correctly!** 🎉

---

## **Next Steps After Verification**

Once confirmed working:

1. Remove debug code
2. Test on multiple Android versions (10, 11, 12, 13, 14)
3. Test battery impact over 24 hours
4. Prepare Play Store submission

---

**Still having issues?** Share the logcat output and I'll help diagnose!
