package com.repscroll.`fun`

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
        private const val CHANNEL = "com.repscroll.fun/overlay"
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
        val accessibilityChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.repscroll.fun/accessibility")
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
                    InstagramAccessibilityService.updateBlockedApps(appStrings)
                    result.success(null)
                }
                "getInstalledApps" -> {
                    val includeIcons = call.argument<Boolean>("includeIcons") ?: true
                    Thread {
                        try {
                            val apps = getInstalledApps(includeIcons)
                            runOnUiThread {
                                result.success(apps)
                            }
                        } catch (e: Exception) {
                            android.util.Log.e("MainActivity", "Error getting installed apps: ${e.message}", e)
                            runOnUiThread {
                                result.error("GET_APPS_ERROR", e.message, null)
                            }
                        }
                    }.start()
                }
                "getAppIcon" -> {
                    val packageName = call.argument<String>("packageName")
                    if (packageName != null) {
                        Thread {
                            try {
                                val iconBase64 = getAppIcon(packageName)
                                runOnUiThread {
                                    result.success(iconBase64)
                                }
                            } catch (e: Exception) {
                                android.util.Log.e("MainActivity", "Error getting app icon: ${e.message}", e)
                                runOnUiThread {
                                    result.success(null)
                                }
                            }
                        }.start()
                    } else {
                        result.error("INVALID_ARGUMENT", "packageName is required", null)
                    }
                }
                "isBlockedAppActive" -> {
                    val lastPkg = InstagramAccessibilityService.lastPackage
                    val isBlocked = InstagramAccessibilityService.isBlockedApp(lastPkg)
                    result.success(isBlocked)
                }
                "getAppNameFromPackage" -> {
                    val packageName = call.argument<String>("packageName")
                    if (packageName != null) {
                        val appName = getAppNameFromPackage(packageName)
                        result.success(appName)
                    } else {
                        result.error("INVALID_ARGUMENT", "packageName is required", null)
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
                            MethodChannel(messenger, "com.repscroll.fun/navigation").invokeMethod("hideBlockOverlay", null)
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
                "openUsageAccessSettings" -> {
                    try {
                        val intent = Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS)
                        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        startActivity(intent)
                        result.success(null)
                    } catch (e: Exception) {
                        android.util.Log.e("MainActivity", "Error opening usage access settings: ${e.message}")
                        result.error("SETTINGS_ERROR", e.message, null)
                    }
                }
                else -> {
                    result.notImplemented()
                }
            }
        }

        // ── Native Monitor Service channel ─────────────────────────────────────
        // Flutter calls these methods to control AppMonitorService.
        // AppMonitorService calls back via methodChannel.invokeMethod(...)
        // with: onForegroundAppChanged, onTimeUpdated, onOverlayShown, onOverlayHidden
        val monitorChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.repscroll.fun/monitor"
        )

        // Give the native service a reference to this channel so it can
        // send events back to Flutter from any thread.
        AppMonitorService.methodChannel = monitorChannel

        monitorChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "startMonitor" -> {
                    val apps = call.argument<List<*>>("blockedApps")
                        ?.mapNotNull { it as? String } ?: emptyList()
                    android.util.Log.d("MainActivity", "startMonitor with apps=$apps")
                    val intent = Intent(this, AppMonitorService::class.java).apply {
                        action = AppMonitorService.ACTION_START
                        putStringArrayListExtra(
                            AppMonitorService.EXTRA_BLOCKED_APPS,
                            ArrayList(apps)
                        )
                    }
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        startForegroundService(intent)
                    } else {
                        startService(intent)
                    }
                    result.success(true)
                }

                "stopMonitor" -> {
                    android.util.Log.d("MainActivity", "stopMonitor called")
                    val intent = Intent(this, AppMonitorService::class.java).apply {
                        action = AppMonitorService.ACTION_STOP
                    }
                    startService(intent)
                    result.success(true)
                }

                "updateBlockedApps" -> {
                    val apps = call.argument<List<*>>("blockedApps")
                        ?.mapNotNull { it as? String } ?: emptyList()
                    android.util.Log.d("MainActivity", "updateBlockedApps: $apps")
                    val intent = Intent(this, AppMonitorService::class.java).apply {
                        action = AppMonitorService.ACTION_UPDATE_APPS
                        putStringArrayListExtra(
                            AppMonitorService.EXTRA_BLOCKED_APPS,
                            ArrayList(apps)
                        )
                    }
                    startService(intent)
                    result.success(true)
                }

                "hideOverlay" -> {
                    // Flutter earned time via pushups — tell native to hide overlay
                    val intent = Intent(this, AppMonitorService::class.java).apply {
                        action = AppMonitorService.ACTION_HIDE_OVERLAY
                    }
                    startService(intent)
                    result.success(true)
                }

                "isMonitorRunning" -> {
                    result.success(AppMonitorService.isRunning)
                }

                "checkUsagePermission" -> {
                    val granted = try {
                        val usm = getSystemService(
                            android.app.usage.UsageStatsManager::class.java
                        )
                        val stats = usm.queryUsageStats(
                            android.app.usage.UsageStatsManager.INTERVAL_DAILY,
                            System.currentTimeMillis() - 1000 * 60,
                            System.currentTimeMillis()
                        )
                        stats != null && stats.isNotEmpty()
                    } catch (e: Exception) {
                        false
                    }
                    result.success(granted)
                }

                else -> result.notImplemented()
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        handleIntent(intent)
    }

    override fun onResume() {
        super.onResume()
        // OverlayService is no longer needed as we use MainActivity for overlay
        // startOverlayServiceIfNeeded() 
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
        // We do strictly NOTHING here regarding window type.
        // Changing window type after addition causes a crash (IllegalArgumentException).
        // Standard Activity launch from AccessibilityService is sufficient to block the screen.
        android.util.Log.d("MainActivity", "Using standard Activity window for blocking (skipping type modification).")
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
                    MethodChannel(messenger, "com.repscroll.fun/navigation").invokeMethod("showBlockOverlay", mapOf(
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
                MethodChannel(messenger, "com.repscroll.fun/navigation").invokeMethod("openExercise", null)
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
        // if (requestCode == REQUEST_CODE_OVERLAY) {
        //     if (checkOverlayPermission()) {
        //         startOverlayServiceIfNeeded()
        //     }
        // }
    }
    
        private fun scheduleShowOverlayWork() {
            // Use WorkManager to show overlay from background
            // WorkManager can start expedited work even when app is backgrounded
            // Since the service is already running, we just need to send it an intent
            val workRequest = OneTimeWorkRequestBuilder<ShowOverlayWorker>()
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
        
        private fun getAppIcon(packageName: String): String? {
            return try {
                val pm = packageManager
                val appInfo = pm.getApplicationInfo(packageName, 0)
                val icon = appInfo.loadIcon(pm)
                drawableToBase64(icon)
            } catch (e: Exception) {
                android.util.Log.e("MainActivity", "Error getting icon for $packageName: ${e.message}", e)
                null
            }
        }
        
        private fun getInstalledApps(includeIcons: Boolean): List<Map<String, Any>> {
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
                            
                            val appMap = mutableMapOf<String, Any>(
                                "packageName" to appInfo.packageName,
                                "appName" to appName
                            )
                            
                            if (includeIcons) {
                                // Get app icon and convert to base64
                                val icon = appInfo.loadIcon(pm)
                                val iconBase64 = drawableToBase64(icon)
                                appMap["iconBase64"] = (iconBase64 ?: "")
                            }
                            
                            apps.add(appMap)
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
