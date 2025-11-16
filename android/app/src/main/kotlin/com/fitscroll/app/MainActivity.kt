package com.fitscroll.app

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.annotation.NonNull
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.ExistingWorkPolicy
import androidx.work.OutOfQuotaPolicy
import kotlin.jvm.JvmStatic
import android.accessibilityservice.AccessibilityService
import android.content.ComponentName
import android.view.WindowManager

class MainActivity : FlutterActivity() {
    private var flutterEngine: FlutterEngine? = null
    private var isOverlayMode = false

    companion object {
        private const val CHANNEL = "com.fitscroll.app/overlay"
        private const val REQUEST_CODE_OVERLAY = 1001
        private const val EXTRA_OVERLAY_MODE = "overlay_mode"
        private const val EXTRA_BLOCKED_APP_NAME = "blocked_app_name"
        private var methodChannel: MethodChannel? = null

        @JvmStatic
        fun openExerciseScreen() {
            android.util.Log.d("MainActivity", "openExerciseScreen called")
            // This method is called from OverlayService which handles launching the app
            // Just invoke the method channel to trigger navigation
            if (methodChannel != null) {
                android.util.Log.d("MainActivity", "MethodChannel is not null, invoking openExercise")
                methodChannel?.invokeMethod("openExercise", null)
            } else {
                android.util.Log.w("MainActivity", "MethodChannel is null, cannot invoke openExercise")
            }
        }

        @JvmStatic
        fun launchAsOverlay(context: android.content.Context, appName: String) {
            val intent = android.content.Intent(context, MainActivity::class.java).apply {
                putExtra(EXTRA_OVERLAY_MODE, true)
                putExtra(EXTRA_BLOCKED_APP_NAME, appName)
                addFlags(android.content.Intent.FLAG_ACTIVITY_NEW_TASK)
                addFlags(android.content.Intent.FLAG_ACTIVITY_CLEAR_TOP)
                addFlags(android.content.Intent.FLAG_ACTIVITY_SINGLE_TOP)
            }
            context.startActivity(intent)
        }
    }

    override fun configureFlutterEngine(@NonNull flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        this.flutterEngine = flutterEngine
        
        // Setup accessibility service method channel
        val accessibilityChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.fitscroll.app/accessibility")
        InstagramAccessibilityService.methodChannel = accessibilityChannel
        accessibilityChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "isAccessibilityEnabled" -> {
                    result.success(isAccessibilityServiceEnabled())
                }
                "openAccessibilitySettings" -> {
                    openAccessibilitySettings()
                    result.success(null)
                }
                "updateBlockedApps" -> {
                    val apps = call.arguments as? List<*> ?: emptyList<Any>()
                    val appStrings = apps.mapNotNull { it as? String }
                    com.fitscroll.app.InstagramAccessibilityService.updateBlockedApps(appStrings)
                    result.success(null)
                }
                "getInstalledApps" -> {
                    try {
                        val apps = getInstalledApps()
                        result.success(apps)
                    } catch (e: Exception) {
                        android.util.Log.e("MainActivity", "Error getting installed apps: ${e.message}", e)
                        result.error("GET_APPS_ERROR", e.message, null)
                    }
                }
                else -> {
                    result.notImplemented()
                }
            }
        }
        
        // Setup overlay method channel
        methodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        methodChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "showOverlay" -> {
                    android.util.Log.d("MainActivity", "showOverlay method channel called - launching overlay activity")
                    // Launch the MainActivity in overlay mode to truly block access
                    val arguments = call.arguments as? Map<*, *>
                    val packageName = arguments?.get("packageName") as? String ?: "This app"

                    // Convert package name to user-friendly app name for display
                    val appName = getAppNameFromPackage(packageName)

                    try {
                        // Check permissions first
                        if (!checkOverlayPermission()) {
                            android.util.Log.w("MainActivity", "Overlay permission not granted, cannot show overlay")
                            result.success(false)
                            return@setMethodCallHandler
                        }

                        // Launch MainActivity in overlay mode
                        launchAsOverlay(applicationContext, appName)

                        result.success(true)
                    } catch (e: Exception) {
                        android.util.Log.e("MainActivity", "Error launching overlay: ${e.message}", e)
                        result.success(false)
                    }
                }
                "hideOverlay" -> {
                    android.util.Log.d("MainActivity", "hideOverlay method channel called - using Flutter overlay")
                    // Hide Flutter overlay by invoking navigation method
                    try {
                        flutterEngine?.dartExecutor?.binaryMessenger?.let { messenger ->
                            MethodChannel(messenger, "com.fitscroll.app/navigation").invokeMethod("hideBlockOverlay", null)
                        }

                        // DEPRECATED: No longer using native overlay service
                        // val intent = Intent(this@MainActivity, OverlayService::class.java)
                        // intent.action = "HIDE_OVERLAY"
                        // startService(intent)

                        result.success(true)
                    } catch (e: Exception) {
                        android.util.Log.e("MainActivity", "Error hiding Flutter overlay: ${e.message}", e)
                        result.success(false)
                    }
                }
                "checkOverlayPermission" -> {
                    result.success(checkOverlayPermission())
                }
                else -> {
                    result.notImplemented()
                }
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        handleIntent(intent)
    }

    override fun onResume() {
        super.onResume()
        // Start overlay service when app is in foreground and keep it running
        // This is the only legal way to start a foreground service on Android 12+
        if (checkOverlayPermission()) {
            startOverlayServiceIfNeeded()
        }
        handleIntent(intent)
    }

    override fun onAttachedToWindow() {
        super.onAttachedToWindow()
        if (isOverlayMode && checkOverlayPermission()) {
            configureOverlayWindow()
        }
    }

    override fun onStart() {
        super.onStart()
        handleIntent(intent)
    }

    private fun configureOverlayWindow() {
        try {
            // Get the window manager and set overlay window parameters
            val window = window
            val layoutParams = window.attributes

            // For blocking overlay, we need:
            // - TYPE_APPLICATION_OVERLAY to appear on top of other apps
            // - FLAG_NOT_TOUCH_MODAL so it blocks touches to apps behind it
            // - FLAG_NOT_FOCUSABLE to prevent stealing focus
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                layoutParams.type = WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
            } else {
                @Suppress("DEPRECATION")
                layoutParams.type = WindowManager.LayoutParams.TYPE_PHONE
            }

            // Set flags to block interaction with underlying apps
            layoutParams.flags = layoutParams.flags or
                    WindowManager.LayoutParams.FLAG_NOT_TOUCH_MODAL or
                    WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                    WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN or
                    WindowManager.LayoutParams.FLAG_FULLSCREEN

            // Ensure overlay covers the entire screen
            layoutParams.width = WindowManager.LayoutParams.MATCH_PARENT
            layoutParams.height = WindowManager.LayoutParams.MATCH_PARENT

            // Set to appear on top
            layoutParams.gravity = android.view.Gravity.TOP or android.view.Gravity.START
            layoutParams.x = 0
            layoutParams.y = 0

            window.attributes = layoutParams
            android.util.Log.d("MainActivity", "Overlay window configured successfully")
        } catch (e: Exception) {
            android.util.Log.e("MainActivity", "Error configuring overlay window: ${e.message}", e)
        }
    }
    
    private fun startOverlayServiceIfNeeded() {
        val intent = Intent(this, OverlayService::class.java)
        intent.action = "START"
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            startForegroundService(intent)
        } else {
            startService(intent)
        }
    }

    private fun handleIntent(intent: Intent?) {
        if (intent == null) return

        val action = intent.getStringExtra("action")
        val overlayMode = intent.getBooleanExtra(EXTRA_OVERLAY_MODE, false)

        // Check if this is an overlay launch
        if (overlayMode) {
            isOverlayMode = true
            val blockedAppName = intent.getStringExtra(EXTRA_BLOCKED_APP_NAME) ?: "This app"

            // Pass the blocked app info to Flutter for display
            flutterEngine?.dartExecutor?.binaryMessenger?.let { messenger ->
                try {
                    MethodChannel(messenger, "com.fitscroll.app/navigation").invokeMethod("showBlockOverlay", mapOf(
                        "appName" to blockedAppName
                    ))
                    android.util.Log.d("MainActivity", "Navigated to block overlay for: $blockedAppName")
                } catch (e: Exception) {
                    android.util.Log.e("MainActivity", "Error navigating to block overlay: ${e.message}", e)
                }
            }
        }

        if (action == "open_exercise") {
            android.util.Log.d("MainActivity", "Handling open_exercise intent")
            // Send message to Flutter to navigate to exercise screen
            // Use the overlay channel since that's what Flutter is listening to
            methodChannel?.invokeMethod("openExercise", null)

            // Also try the navigation channel as fallback
            flutterEngine?.dartExecutor?.binaryMessenger?.let { messenger: io.flutter.plugin.common.BinaryMessenger ->
                MethodChannel(messenger, "com.fitscroll.app/navigation").invokeMethod("openExercise", null)
            }
        }
    }

    private fun checkOverlayPermission(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            Settings.canDrawOverlays(this)
        } else {
            true
        }
    }

    private fun requestOverlayPermission() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            val intent = Intent(
                Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                Uri.parse("package:$packageName")
            )
            startActivityForResult(intent, REQUEST_CODE_OVERLAY)
        }
    }

    private fun startOverlayService() {
        // Use helper with application context
        OverlayHelper.startOverlayService(this)
    }

    private fun stopOverlayService() {
        // Use helper with application context
        OverlayHelper.stopOverlayService(this)
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == REQUEST_CODE_OVERLAY) {
            if (checkOverlayPermission()) {
                startOverlayServiceIfNeeded()
            }
        }
    }
    
        private fun scheduleShowOverlayWork() {
            // Use WorkManager to show overlay from background
            // WorkManager can start expedited work even when app is backgrounded
            // Since the service is already running, we just need to send it an intent
            val workRequest = OneTimeWorkRequestBuilder<com.fitscroll.app.ShowOverlayWorker>()
                .setExpedited(OutOfQuotaPolicy.RUN_AS_NON_EXPEDITED_WORK_REQUEST)
                .build()
            
            WorkManager.getInstance(this)
                .enqueueUniqueWork(
                    "showOverlay",
                    ExistingWorkPolicy.REPLACE,
                    workRequest
                )
            
            android.util.Log.d("MainActivity", "Scheduled WorkManager to show overlay")
        }
        
        private fun isAccessibilityServiceEnabled(): Boolean {
            val serviceName = ComponentName(this, InstagramAccessibilityService::class.java).flattenToString()
            val enabledServices = Settings.Secure.getString(
                contentResolver,
                Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES
            ) ?: return false
            val isAccessibilityEnabled = Settings.Secure.getInt(
                contentResolver,
                Settings.Secure.ACCESSIBILITY_ENABLED,
                0
            )
            return isAccessibilityEnabled == 1 && enabledServices.contains(serviceName)
        }
        
        private fun openAccessibilitySettings() {
            try {
                val intent = Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS)
                startActivity(intent)
            } catch (e: Exception) {
                android.util.Log.e("MainActivity", "Error opening accessibility settings: ${e.message}", e)
            }
        }
        
        private fun getInstalledApps(): List<Map<String, Any>> {
            val apps = mutableListOf<Map<String, Any>>()
            val installedPackages = mutableSetOf<String>()
            
            try {
                val pm = this.packageManager
                val selfPackage = this.packageName
                
                // Use LauncherApps service to get only launchable apps (like DigiPaws)
                // This automatically filters out system services and non-launchable apps
                val launcherApps = getSystemService(android.content.pm.LauncherApps::class.java)
                val profiles = launcherApps.profiles
                
                // Load installed apps from all profiles (including work profile)
                for (profile in profiles) {
                    val launcherActivities = launcherApps.getActivityList(null, profile)
                    val appInfos = launcherActivities
                        .mapNotNull { it.applicationInfo }
                        .filter { it.packageName != selfPackage }
                    
                    appInfos.forEach { appInfo ->
                        if (!installedPackages.contains(appInfo.packageName)) {
                            installedPackages.add(appInfo.packageName)
                            
                            val appName = appInfo.loadLabel(pm).toString()
                            
                            // Get app icon and convert to base64
                            val icon = appInfo.loadIcon(pm)
                            val iconBase64 = drawableToBase64(icon)
                            
                            apps.add(mapOf(
                                "packageName" to appInfo.packageName,
                                "appName" to appName,
                                "iconBase64" to (iconBase64 ?: "")
                            ))
                        }
                    }
                }
                
                // Sort by app name
                apps.sortBy { (it["appName"] as String).lowercase() }
            } catch (e: Exception) {
                android.util.Log.e("MainActivity", "Error getting installed apps: ${e.message}", e)
            }
            return apps
        }
        
        private fun drawableToBase64(drawable: android.graphics.drawable.Drawable): String? {
            return try {
                val bitmap = when (drawable) {
                    is android.graphics.drawable.BitmapDrawable -> {
                        drawable.bitmap ?: return null
                    }
                    else -> {
                        // Convert drawable to bitmap
                        val width = drawable.intrinsicWidth.coerceAtLeast(1).coerceAtMost(512)
                        val height = drawable.intrinsicHeight.coerceAtLeast(1).coerceAtMost(512)
                        val bitmap = android.graphics.Bitmap.createBitmap(width, height, android.graphics.Bitmap.Config.ARGB_8888)
                        val canvas = android.graphics.Canvas(bitmap)
                        drawable.setBounds(0, 0, width, height)
                        drawable.draw(canvas)
                        bitmap
                    }
                }

                // Resize to reasonable size for transmission (64x64 for better quality)
                val targetSize = 64
                val resizedBitmap = if (bitmap.width != targetSize || bitmap.height != targetSize) {
                    android.graphics.Bitmap.createScaledBitmap(bitmap, targetSize, targetSize, true)
                } else {
                    bitmap
                }

                // Convert to base64 with PNG compression
                val outputStream = java.io.ByteArrayOutputStream()
                resizedBitmap.compress(android.graphics.Bitmap.CompressFormat.PNG, 85, outputStream)
                val byteArray = outputStream.toByteArray()

                // Clean up bitmaps if we created a resized one
                if (resizedBitmap != bitmap) {
                    resizedBitmap.recycle()
                }
                if (bitmap != drawable && drawable !is android.graphics.drawable.BitmapDrawable) {
                    bitmap.recycle()
                }

                android.util.Base64.encodeToString(byteArray, android.util.Base64.NO_WRAP)
            } catch (e: Exception) {
                android.util.Log.e("MainActivity", "Error converting drawable to base64: ${e.message}", e)
                null
            }
        }

        private fun getAppNameFromPackage(packageName: String): String {
            return try {
                val pm = packageManager
                val appInfo = pm.getApplicationInfo(packageName, 0)
                pm.getApplicationLabel(appInfo).toString()
            } catch (e: Exception) {
                android.util.Log.d("MainActivity", "Could not get app name for $packageName: ${e.message}")
                // Return a more intelligent fallback that reconstructs app names from package names
                when {
                    packageName.contains("instagram") -> "Instagram"
                    packageName.contains("tiktok") -> "TikTok"
                    packageName.contains("facebook") -> "Facebook"
                    packageName.contains("youtube") -> "YouTube"
                    packageName.contains("twitter") -> "Twitter"
                    packageName.contains("snapchat") -> "Snapchat"
                    packageName.contains("whatsapp") -> "WhatsApp"
                    packageName.contains("chrome") -> "Google Chrome"
                    packageName.contains("firefox") -> "Firefox"
                    packageName.contains("netflix") -> "Netflix"
                    packageName.contains("spotify") -> "Spotify"
                    packageName.contains("discord") -> "Discord"
                    packageName.contains("telegram") -> "Telegram"
                    packageName.contains("gmail") -> "Gmail"
                    packageName.contains("messenger") -> "Messenger"
                    else -> reconstructAppNameFromPackage(packageName)
                }
            }
        }

        private fun reconstructAppNameFromPackage(packageName: String): String {
            return try {
                // Skip common prefixes and split by dots
                val parts = packageName.split(".")
                    .filter { it.isNotEmpty() && !it.contains("android") && !it.contains("google") }
                    .takeLast(2) // Take last 2 meaningful parts

                if (parts.size == 1) {
                    return parts[0].replaceFirstChar { it.uppercase() }
                } else {
                    // If we have multiple parts, capitalize each and join
                    return parts.joinToString(" ") { part ->
                        part.replaceFirstChar { it.uppercase() }
                    }
                }
            } catch (e: Exception) {
                // Final fallback - just the last part capitalized
                val lastPart = packageName.substringAfterLast(".")
                return lastPart.replaceFirstChar { it.uppercase() }
            }
        }
    }
