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
        
        // Setup overlay method channel
        methodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        methodChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "showOverlay" -> {
                    android.util.Log.d("MainActivity", "showOverlay method channel called")
                    if (checkOverlayPermission()) {
                        android.util.Log.d("MainActivity", "Overlay permission granted")
                        
                        // Use WorkManager to show overlay from background
                        // WorkManager can trigger work even when app is backgrounded
                        // The service is already running (started in onResume), we just need to tell it to show overlay
                        scheduleShowOverlayWork()
                        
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
}