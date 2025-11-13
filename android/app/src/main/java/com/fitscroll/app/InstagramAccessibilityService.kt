package com.fitscroll.app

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
        private const val METHOD_CHANNEL = "com.fitscroll.app/accessibility"
        
        // Method channel for communicating with Flutter
        var methodChannel: MethodChannel? = null
        
        // Track last processed package to prevent duplicate events
        private var lastPackage: String = ""
        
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
        private fun isBlockedApp(packageName: String): Boolean {
            return blockedApps.contains(packageName)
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
        
        // Self-exclusion: ignore our own app
        val selfPackage = this.packageName
        if (packageName == selfPackage) {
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
                    notifyFlutterAppSwitch(actualForegroundApp, isBlocked)
                }
            }
            return
        }
        
        // Exclude launcher/home screen apps
        if (isLauncherApp(packageName)) {
            Log.d(TAG, "Launcher app detected: $packageName, treating as blocked app inactive")
            lastPackage = packageName
            // Notify Flutter that no blocked app is active (launcher is foreground)
            notifyFlutterAppSwitch(packageName, false)
            return
        }
        
        // For other apps, verify the actual foreground app before reporting
        // This prevents false negatives when system overlays appear
        val actualForegroundApp = getActualForegroundApp()
        if (actualForegroundApp != null && actualForegroundApp != packageName) {
            // The event package doesn't match the actual foreground app
            // This can happen with overlays or system UI
            Log.d(TAG, "Event package ($packageName) doesn't match actual foreground ($actualForegroundApp), using actual")
            val isBlocked = isBlockedApp(actualForegroundApp)
            lastPackage = actualForegroundApp
            notifyFlutterAppSwitch(actualForegroundApp, isBlocked)
            return
        }
        
        lastPackage = packageName
        Log.d(TAG, "App switched to: $packageName")
        
        // Check if it's a blocked app
        val isBlocked = isBlockedApp(packageName)
        
        // Notify Flutter about the app switch
        notifyFlutterAppSwitch(packageName, isBlocked)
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
            Log.d(TAG, "Notified Flutter: package=$packageName, isBlocked=$isBlocked")
        } catch (e: Exception) {
            // If Flutter is not available (e.g., app was killed), log but don't crash
            // The service will continue running and Flutter will reconnect when app is reopened
            Log.w(TAG, "Could not notify Flutter (may be killed): ${e.message}")
            // Note: Flutter will reconnect when the app is reopened and re-register the method channel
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

