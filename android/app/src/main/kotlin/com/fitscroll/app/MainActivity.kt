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

class MainActivity : FlutterActivity() {
    private var flutterEngine: FlutterEngine? = null
    
    companion object {
        private const val CHANNEL = "com.fitscroll.app/overlay"
        private const val REQUEST_CODE_OVERLAY = 1001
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
                    android.util.Log.d("MainActivity", "showOverlay method channel called")
                    if (checkOverlayPermission()) {
                        android.util.Log.d("MainActivity", "Overlay permission granted")
                        
                        // Get package name from arguments if provided
                        val arguments = call.arguments as? Map<*, *>
                        val packageName = arguments?.get("packageName") as? String
                        
                        // Send intent to overlay service with package name
                        val intent = Intent(this@MainActivity, com.fitscroll.app.OverlayService::class.java)
                        intent.action = "SHOW_OVERLAY"
                        if (packageName != null && packageName.isNotEmpty()) {
                            intent.putExtra("packageName", packageName)
                        }
                        startService(intent)
                        
                        result.success(true)
                    } else {
                        android.util.Log.w("MainActivity", "Overlay permission not granted")
                        requestOverlayPermission()
                        result.success(false)
                    }
                }
                "hideOverlay" -> {
                    // Tell service to hide overlay (but keep service running)
                    android.util.Log.d("MainActivity", "hideOverlay method channel called")
                    val intent = Intent(this@MainActivity, OverlayService::class.java)
                    intent.action = "HIDE_OVERLAY"
                    startService(intent)
                    result.success(true)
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

    override fun onStart() {
        super.onStart()
        handleIntent(intent)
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
        val action = intent?.getStringExtra("action")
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
    }