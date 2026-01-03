package com.repscroll.`fun`

import android.accessibilityservice.AccessibilityService
import android.content.Intent
import android.util.Log
import android.view.accessibility.AccessibilityEvent
import io.flutter.plugin.common.MethodChannel

/**
 * Accessibility Service for detecting Instagram app openings in real-time.
 * This replaces the polling-based UsageStats approach with event-driven detection.
 * 
 * Based on DigiPaws implementation pattern:
 * - Listens for TYPE_WINDOW_STATE_CHANGED events
 * - Extracts package name from events
 * - Uses debouncing to prevent duplicate processing
 * - Communicates with Flutter via MethodChannel
 */
class InstagramAccessibilityService : AccessibilityService() {
    
    companion object {
        private const val TAG = "AppBlockingAccessibility"
        private const val METHOD_CHANNEL = "com.repscroll.fun/accessibility"
        
        // Method channel for communicating with Flutter
        var methodChannel: MethodChannel? = null
        
        // Track last processed package to prevent duplicate events
        var lastPackage: String = ""
        
        // Blocked apps list (updated from Flutter)
        private var blockedApps: Set<String> = setOf("com.instagram.android") // Default to Instagram
        
        /**
         * Update the list of blocked apps from Flutter
         */
        fun updateBlockedApps(apps: List<String>) {
            blockedApps = apps.toSet()
            Log.d(TAG, "Updated blocked apps list: $blockedApps")
        }
        
        /**
         * Check if a package is in the blocked apps list
         */
        fun isBlockedApp(packageName: String): Boolean {
            return blockedApps.contains(packageName)
        }
    }
    
    private val handler = android.os.Handler(android.os.Looper.getMainLooper())
    private var isMonitoring = false
    private var currentBlockedPackage: String? = null
    // Runnable to deduct time every second
    private val deductionRunnable = object : Runnable {
        override fun run() {
            if (!isMonitoring) return
            
            // Check daily reset
            TimeBankManager.checkDailyReset(this@InstagramAccessibilityService)
            
            // Deduct time
            val deducted = TimeBankManager.deductSecond(this@InstagramAccessibilityService)
            val remaining = TimeBankManager.getBalanceSeconds(this@InstagramAccessibilityService)
            
            Log.d(TAG, "Time deducted. Remaining: $remaining seconds")
            
            if (!deducted || remaining <= 0) {
                Log.d(TAG, "Time ran out! Launching Block Screen.")
                
                val packageName = currentBlockedPackage ?: "com.instagram.android"
                val appName = try {
                    val appInfo = packageManager.getApplicationInfo(packageName, 0)
                    packageManager.getApplicationLabel(appInfo).toString()
                } catch (e: Exception) {
                    "Instagram"
                }
                
                // Launch Flutter Activity
                val intent = Intent(this@InstagramAccessibilityService, MainActivity::class.java)
                intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                intent.putExtra("overlay_mode", true)
                intent.putExtra("blocked_app_name", appName)
                startActivity(intent)
            } else {
                // Time remaining, do nothing (Activity will handle itself)
                // OverlayService.hideOverlay() 
            }
            
            // Notify Flutter if alive (optional, for UI sync)
            notifyFlutterTimeUpdate(remaining)
            
            // Schedule next tick
            handler.postDelayed(this, 1000)
        }
    }
    
    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        if (event == null) return
        
        // Only process window state changed events (app switches)
        if (event.eventType != AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED) {
            return
        }
        
        val packageName = event.packageName?.toString() ?: return
        
        // Debouncing: skip if same package as last event
        if (lastPackage == packageName) {
            return
        }
        
        // Self-exclusion: stop monitoring if switched to our own app (e.g. block screen)
        val selfPackage = this.packageName
        if (packageName == selfPackage) {
            Log.d(TAG, "Switched to self (RepScroll). Stopping monitoring.")
            lastPackage = packageName
            stopMonitoring()
            return
        }
        
        // Exclude system UI overlays (notification panel, etc.) - these are not app switches
        if (packageName == "com.android.systemui") {
            // System UI overlay appeared - check actual foreground app
            val actualForegroundApp = getActualForegroundApp()
            if (actualForegroundApp != null) {
                Log.d(TAG, "System UI overlay detected, actual foreground app: $actualForegroundApp")
                // Only update if the actual foreground app is different from what we last reported
                if (actualForegroundApp != lastPackage) {
                    val isBlocked = isBlockedApp(actualForegroundApp)
                    lastPackage = actualForegroundApp
                    handleAppSwitch(actualForegroundApp, isBlocked)
                }
            }
            return
        }
        
        // Exclude launcher/home screen apps
        if (isLauncherApp(packageName)) {
            Log.d(TAG, "Launcher app detected: $packageName, treating as blocked app inactive")
            lastPackage = packageName
            handleAppSwitch(packageName, false)
            return
        }
        
        // For other apps, verify the actual foreground app before reporting
        // This prevents false negatives when system overlays appear
        val actualForegroundApp = getActualForegroundApp()
        if (actualForegroundApp != null && actualForegroundApp != packageName) {
            // If actual foreground is System UI, it's likely just a transient overlay (notification shade, volume, etc.)
            // In this case, we should trust the event package which represents the app the user is interacting with
            if (actualForegroundApp == "com.android.systemui") {
                Log.d(TAG, "Actual foreground is SystemUI, ignoring and trusting event package: $packageName")
            } else {
                // The event package doesn't match the actual foreground app, and it's not System UI
                // This usually means the event was for a background activity or the user quickly switched
                Log.d(TAG, "Event package ($packageName) doesn't match actual foreground ($actualForegroundApp), using actual")
                val isBlocked = isBlockedApp(actualForegroundApp)
                lastPackage = actualForegroundApp
                handleAppSwitch(actualForegroundApp, isBlocked)
                return
            }
        }
        
        lastPackage = packageName
        Log.d(TAG, "App switched to: $packageName")
        
        // Check if it's a blocked app
        val isBlocked = isBlockedApp(packageName)
        handleAppSwitch(packageName, isBlocked)
    }
    
    private fun handleAppSwitch(packageName: String, isBlocked: Boolean) {
        // Notify Flutter (best effort)
        notifyFlutterAppSwitch(packageName, isBlocked)
        
        if (isBlocked) {
            Log.d(TAG, "Blocked app active: $packageName. Starting monitoring.")
            startMonitoring(packageName)
        } else {
            Log.d(TAG, "Blocked app inactive. Stopping monitoring.")
            stopMonitoring()
        }
    }
    
    private fun startMonitoring(packageName: String) {
        if (isMonitoring && currentBlockedPackage == packageName) return
        
        isMonitoring = true
        currentBlockedPackage = packageName
        
        // Check balance immediately
        val balance = TimeBankManager.getBalanceSeconds(this)
        if (balance <= 0) {
            val appName = try {
                val appInfo = packageManager.getApplicationInfo(packageName, 0)
                packageManager.getApplicationLabel(appInfo).toString()
            } catch (e: Exception) {
                "Instagram" 
            }
            
            Log.d(TAG, "Blocked app opened with 0 time. Launching Block Screen for $appName.")
            
            // Launch Flutter Activity
            val intent = Intent(this, MainActivity::class.java)
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            intent.putExtra("overlay_mode", true)
            intent.putExtra("blocked_app_name", appName)
            startActivity(intent)
        }
        
        // Start timer
        handler.removeCallbacks(deductionRunnable)
        handler.post(deductionRunnable)
    }
    
    private fun stopMonitoring() {
        isMonitoring = false
        currentBlockedPackage = null
        handler.removeCallbacks(deductionRunnable)
        
        // Hide overlay when leaving blocked app
        OverlayService.hideOverlay()
    }
    
    /**
     * Get the actual foreground app by checking rootInActiveWindow
     * This is more reliable than event.packageName for detecting the true foreground app
     */
    private fun getActualForegroundApp(): String? {
        return try {
            val rootNode = rootInActiveWindow
            rootNode?.packageName?.toString()
        } catch (e: Exception) {
            Log.e(TAG, "Error getting root window: ${e.message}", e)
            null
        }
    }
    
    /**
     * Notify Flutter about app switch via method channel
     */
    private fun notifyFlutterAppSwitch(packageName: String, isBlocked: Boolean) {
        try {
            methodChannel?.invokeMethod("onAppSwitch", mapOf(
                "packageName" to packageName,
                "isBlocked" to isBlocked
            ))
        } catch (e: Exception) {
            // Flutter might be dead, ignore
        }
    }
    
    private fun notifyFlutterTimeUpdate(seconds: Long) {
        try {
            methodChannel?.invokeMethod("onTimeUpdate", seconds)
        } catch (e: Exception) {
            // Flutter might be dead, ignore
        }
    }
    
    override fun onInterrupt() {
        Log.d(TAG, "Service interrupted")
    }
    
    override fun onServiceConnected() {
        super.onServiceConnected()
        Log.d(TAG, "InstagramAccessibilityService connected")
    }
    
    override fun onDestroy() {
        super.onDestroy()
        Log.d(TAG, "InstagramAccessibilityService destroyed")
        stopMonitoring()
    }
    
    /**
     * Check if a package is a launcher/home screen app
     */
    private fun isLauncherApp(packageName: String): Boolean {
        val pkgLower = packageName.lowercase()
        // Common launcher package patterns
        return pkgLower.contains("launcher") ||
               pkgLower.contains("home") ||
               pkgLower.contains("nexuslauncher") ||
               pkgLower.contains("trebuchet") ||
               pkgLower.contains("nova") ||
               pkgLower.contains("action") ||
               pkgLower.contains("apex") ||
               pkgLower.contains("adw") ||
               pkgLower.contains("holo") ||
               pkgLower.contains("smart") ||
               pkgLower.contains("go") ||
               pkgLower.contains("miui") ||
               pkgLower.contains("oneui") ||
               pkgLower.contains("oxygen") ||
               pkgLower.contains("coloros") ||
               pkgLower.contains("funtouch") ||
               pkgLower.contains("emui")
    }
}

