package com.repscroll.`fun`

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.graphics.Color
import android.graphics.PixelFormat
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.provider.Settings
import android.util.Log
import android.view.Gravity
import android.view.LayoutInflater
import android.view.View
import android.view.WindowManager
import android.widget.Button
import android.widget.TextView
import androidx.core.app.NotificationCompat
import io.flutter.plugin.common.MethodChannel

/**
 * AppMonitorService — Native Foreground Service for app usage tracking.
 *
 * This is the production-grade solution. It runs as a persistent Android Foreground
 * Service (so Android 14+ cannot kill it) and polls UsageStatsManager using a native
 * Handler on the main thread — NOT from a Flutter Dart isolate.
 *
 * Key design decisions for Android 14+ / 16+:
 * - foregroundServiceType="dataSync" declared in manifest (required for API 34+)
 * - Uses ACTIVITY_RESUMED event (API 29+) instead of deprecated MOVE_TO_FOREGROUND
 * - Overlay uses TYPE_APPLICATION_OVERLAY (SYSTEM_ALERT_WINDOW)
 * - Activity launch from overlay button uses user-gesture PendingIntent (always allowed)
 * - SharedPreferences bridged to Flutter via "FlutterSharedPreferences" file + "flutter." prefix
 */
class AppMonitorService : Service() {

    companion object {
        private const val TAG = "AppMonitorService"

        // Actions for Intent-based control
        const val ACTION_START = "com.repscroll.fun.START_MONITOR"
        const val ACTION_STOP = "com.repscroll.fun.STOP_MONITOR"
        const val ACTION_UPDATE_APPS = "com.repscroll.fun.UPDATE_BLOCKED_APPS"
        const val ACTION_HIDE_OVERLAY = "com.repscroll.fun.HIDE_OVERLAY"
        const val EXTRA_BLOCKED_APPS = "blocked_apps"

        // Notification
        private const val NOTIFICATION_CHANNEL_ID = "repscroll_native_monitor"
        private const val NOTIFICATION_CHANNEL_NAME = "RepScroll Monitor"
        private const val NOTIFICATION_ID = 9001

        // SharedPreferences bridge to Flutter
        // Flutter's shared_preferences stores data in "FlutterSharedPreferences" file
        // and prefixes all keys with "flutter."
        private const val FLUTTER_PREFS_FILE = "FlutterSharedPreferences"
        private const val KEY_BALANCE = "flutter.time_balance_seconds"
        private const val KEY_BLOCKED_APPS = "flutter.blocked_apps_list"

        // Polling interval: 1 second for near-real-time detection
        private const val POLL_INTERVAL_MS = 1000L

        // The MethodChannel reference — set by MainActivity so we can send
        // events back to Flutter (e.g. balance updates, foreground app changes).
        var methodChannel: MethodChannel? = null

        // Track whether the service is running (used by MainActivity to query state)
        var isRunning = false
    }

    // ─── Fields ──────────────────────────────────────────────────────────────

    private val mainHandler = Handler(Looper.getMainLooper())
    private var usm: UsageStatsManager? = null
    private var windowManager: WindowManager? = null
    private var overlayView: View? = null

    // Package names of apps that should be blocked (set by Flutter)
    private val blockedApps = mutableSetOf<String>()

    // Track detected foreground app to avoid redundant processing
    private var currentForegroundApp: String? = null

    // Overlay display state
    private var isOverlayShown = false

    // Timestamp in milliseconds when the currently-blocked app became foreground.
    // -1 means we are not currently tracking a blocked app.
    private var blockedAppStartMs: Long = -1L

    // Accumulator for sub-second (fractional) time not yet deducted from balance.
    // This prevents drift from fractional rounding.
    private var pendingMs: Long = 0L

    // ─── Polling runnable ────────────────────────────────────────────────────

    private val pollTask = object : Runnable {
        override fun run() {
            try {
                pollForegroundApp()
            } catch (e: Exception) {
                Log.e(TAG, "Poll error: ${e.message}", e)
            }
            mainHandler.postDelayed(this, POLL_INTERVAL_MS)
        }
    }

    // ─── Service lifecycle ───────────────────────────────────────────────────

    override fun onCreate() {
        super.onCreate()
        usm = getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
        windowManager = getSystemService(Context.WINDOW_SERVICE) as WindowManager
        createNotificationChannel()
        Log.d(TAG, "Service created")
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_START -> {
                // Read blocked apps from intent or fall back to SharedPreferences
                val fromIntent = intent.getStringArrayListExtra(EXTRA_BLOCKED_APPS)
                if (fromIntent != null) {
                    blockedApps.clear()
                    blockedApps.addAll(fromIntent)
                } else {
                    loadBlockedAppsFromPrefs()
                }

                // Required for Android 14+ (API 34+): startForeground MUST be called
                // within a few seconds of onStartCommand or the service is killed.
                startForeground(NOTIFICATION_ID, buildNotification("Monitoring active"))
                isRunning = true
                startPolling()

                Log.d(TAG, "Monitor STARTED. Blocked apps (${blockedApps.size}): $blockedApps")
            }

            ACTION_STOP -> {
                Log.d(TAG, "Monitor STOPPED via intent")
                gracefulStop()
                stopSelf()
            }

            ACTION_HIDE_OVERLAY -> {
                Log.d(TAG, "HIDE_OVERLAY received from Flutter")
                hideOverlayInternal()
            }

            ACTION_UPDATE_APPS -> {
                val apps = intent.getStringArrayListExtra(EXTRA_BLOCKED_APPS)
                if (apps != null) {
                    blockedApps.clear()
                    blockedApps.addAll(apps)
                    Log.d(TAG, "Updated blocked apps: $blockedApps")
                }
            }
        }

        // START_STICKY: if the OS kills this service, restart it automatically.
        // This is the same pattern used by Screen Time / Stay Focused.
        return START_STICKY
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onDestroy() {
        super.onDestroy()
        stopPolling()
        hideOverlayInternal()
        isRunning = false
        Log.d(TAG, "Service destroyed")
    }

    // ─── Polling logic ───────────────────────────────────────────────────────

    private fun startPolling() {
        mainHandler.removeCallbacks(pollTask)
        mainHandler.post(pollTask)
    }

    private fun stopPolling() {
        mainHandler.removeCallbacks(pollTask)
    }

    private fun pollForegroundApp() {
        val nowMs = System.currentTimeMillis()
        val foreground = getForegroundPackage() ?: return

        val isBlocked = isPackageBlocked(foreground)

        // Detect foreground app changes
        if (foreground != currentForegroundApp) {
            // Settle any outstanding time for the app that JUST left
            if (currentForegroundApp != null && blockedAppStartMs >= 0) {
                settleElapsedTime(nowMs)
            }

            currentForegroundApp = foreground
            Log.d(TAG, "Foreground app: $foreground  blocked=$isBlocked")

            // Notify Flutter (runs on main thread — safe for MethodChannel)
            methodChannel?.invokeMethod(
                "onForegroundAppChanged",
                mapOf("packageName" to foreground, "isBlocked" to isBlocked)
            )

            // Reset per-app tracking
            if (isBlocked) {
                blockedAppStartMs = nowMs
                pendingMs = 0L
            } else {
                blockedAppStartMs = -1L
                pendingMs = 0L
            }
        }

        if (isBlocked) {
            if (blockedAppStartMs < 0) {
                // Edge case: service was started while app was already in foreground
                blockedAppStartMs = nowMs
                pendingMs = 0L
            }

            val balance = readBalance()
            if (balance > 0) {
                // Calculate ACTUAL elapsed milliseconds since last settle
                val elapsedMs = nowMs - blockedAppStartMs + pendingMs
                val elapsedSecs = (elapsedMs / 1000L).toInt()

                if (elapsedSecs >= 1) {
                    // Deduct only whole seconds; keep remainder for next poll
                    val newBalance = maxOf(0, balance - elapsedSecs)
                    writeBalance(newBalance)

                    // Reset the clock origin — keep the sub-second remainder
                    blockedAppStartMs = nowMs
                    pendingMs = elapsedMs % 1000L

                    // Push balance update to Flutter
                    methodChannel?.invokeMethod("onTimeUpdated", newBalance)

                    // Update notification every second while a blocked app is active
                    val mins = newBalance / 60
                    val secs = newBalance % 60
                    val label = currentForegroundApp?.let { getAppLabel(it) } ?: "app"
                    updateNotificationText("$label — ${mins}m ${secs}s remaining")

                    // If overlay was shown while time was being earned, hide it
                    if (isOverlayShown) {
                        hideOverlayInternal()
                    }
                }
                // If < 1 whole second has elapsed, do nothing — wait for next poll

            } else {
                // Balance = 0 → show block overlay
                blockedAppStartMs = nowMs   // reset so we don't over-deduct later
                pendingMs = 0L
                if (!isOverlayShown) {
                    showOverlayInternal(foreground)
                }
            }
        } else {
            // User switched away from a blocked app
            blockedAppStartMs = -1L
            pendingMs = 0L
            if (isOverlayShown) {
                hideOverlayInternal()
            }
            // Reset notification to idle state
            updateNotificationText("Monitoring active")
        }
    }

    /**
     * Called when the foreground app changes mid-session to deduct any sub-second
     * time that was accumulated for the outgoing app.
     */
    private fun settleElapsedTime(nowMs: Long) {
        if (blockedAppStartMs < 0) return
        val elapsedMs = nowMs - blockedAppStartMs + pendingMs
        val elapsedSecs = (elapsedMs / 1000L).toInt()
        if (elapsedSecs >= 1) {
            val balance = readBalance()
            val newBalance = maxOf(0, balance - elapsedSecs)
            writeBalance(newBalance)
            methodChannel?.invokeMethod("onTimeUpdated", newBalance)
        }
    }

    // ─── UsageStatsManager — correct API for every Android version ───────────

    /**
     * Returns the most recently "resumed" (foreground) package name, or null if
     * we can't determine it (e.g. no permission, no data).
     *
     * Android version notes:
     *  - API < 29: MOVE_TO_FOREGROUND = 1
     *  - API 29+:  ACTIVITY_RESUMED  = 1  (MOVE_TO_FOREGROUND deprecated)
     *  Both constants happen to share the value 1, but we use the correct symbolic
     *  constant per API level since the semantics differ slightly.
     *
     *  We query the last 5 seconds and take the LAST matching event so we always
     *  get the most recently foregrounded app.
     */
    private fun getForegroundPackage(): String? {
        return try {
            val end = System.currentTimeMillis()
            // 2-second window: tight enough for 1-second polls, avoids stale events
            val begin = end - 2_000L

            val events = usm?.queryEvents(begin, end) ?: return null
            val event = UsageEvents.Event()
            var foregroundPkg: String? = null

            while (events.hasNextEvent()) {
                events.getNextEvent(event)

                val isResumed = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    // API 29+ — ACTIVITY_RESUMED (value = 1)
                    event.eventType == UsageEvents.Event.ACTIVITY_RESUMED
                } else {
                    // API < 29 — MOVE_TO_FOREGROUND (value = 1, deprecated in 29)
                    @Suppress("DEPRECATION")
                    event.eventType == UsageEvents.Event.MOVE_TO_FOREGROUND
                }

                if (isResumed) {
                    foregroundPkg = event.packageName // Keep iterating to get the latest
                }
            }

            foregroundPkg
        } catch (e: SecurityException) {
            Log.w(TAG, "Usage access not granted: ${e.message}")
            null
        } catch (e: Exception) {
            Log.e(TAG, "Error querying usage events: ${e.message}", e)
            null
        }
    }

    // ─── Blocked-apps matching ───────────────────────────────────────────────

    private fun isPackageBlocked(pkg: String): Boolean {
        // Skip our own app — we never want to block ourselves
        if (pkg == packageName) return false
        return blockedApps.any { pkg == it || pkg.startsWith("$it/") }
    }

    /** Loads blocked apps from Flutter SharedPreferences as a fallback */
    private fun loadBlockedAppsFromPrefs() {
        try {
            val prefs = getSharedPreferences(FLUTTER_PREFS_FILE, Context.MODE_PRIVATE)
            // Flutter stores StringList as a Set<String> in SharedPreferences
            val apps = prefs.getStringSet(KEY_BLOCKED_APPS, emptySet()) ?: emptySet()
            blockedApps.clear()
            blockedApps.addAll(apps)
        } catch (e: Exception) {
            Log.e(TAG, "Failed to load blocked apps from prefs: ${e.message}")
        }
    }

    // ─── SharedPreferences bridge ────────────────────────────────────────────

    private fun readBalance(): Int {
        val prefs = getSharedPreferences(FLUTTER_PREFS_FILE, Context.MODE_PRIVATE)
        return try {
            prefs.getLong(KEY_BALANCE, 0L).toInt()
        } catch (e: ClassCastException) {
            prefs.getInt(KEY_BALANCE, 0)
        }
    }

    private fun writeBalance(seconds: Int) {
        val prefs = getSharedPreferences(FLUTTER_PREFS_FILE, Context.MODE_PRIVATE)
        prefs.edit().putLong(KEY_BALANCE, maxOf(0L, seconds.toLong())).apply()
    }

    // ─── Native overlay (TYPE_APPLICATION_OVERLAY) ───────────────────────────

    /**
     * Shows a full-screen native overlay that blocks interaction with the current app.
     *
     * Why native overlay instead of launching a Flutter Activity?
     * Android 10+ restricts launching Activities from the background UNLESS the app
     * has SYSTEM_ALERT_WINDOW and a visible overlay window. By drawing the overlay
     * FIRST (which a foreground service CAN do), we satisfy that condition for the
     * "Do Pushups" button press, which is a user gesture.
     */
    private fun showOverlayInternal(blockedPackage: String) {
        if (isOverlayShown) return

        if (!Settings.canDrawOverlays(this)) {
            Log.w(TAG, "SYSTEM_ALERT_WINDOW not granted — cannot show overlay")
            // Fallback: send a high-priority notification instead
            sendBlockNotification(blockedPackage)
            return
        }

        try {
            val appName = getAppLabel(blockedPackage)
            val inflater = LayoutInflater.from(this)
            val view = inflater.inflate(R.layout.overlay_block, null)

            // Populate the overlay views
            view.findViewById<TextView>(R.id.tvAppName)?.text = appName
            view.findViewById<TextView>(R.id.tvTimeUp)?.text = "Time's Up!"
            view.findViewById<TextView>(R.id.tvMessage)?.text =
                "Your $appName time has run out.\nDo pushups to earn more scroll time."

            // "Do Pushups" button — launches RepScroll exercise screen
            // This click is a USER GESTURE so it's allowed to start an Activity
            // on all Android versions including 14 and 16.
            val btnPushups = view.findViewById<Button>(R.id.btnDoPushups)
            btnPushups?.setOnClickListener {
                launchExerciseScreen()
            }

            val params = WindowManager.LayoutParams(
                WindowManager.LayoutParams.MATCH_PARENT,
                WindowManager.LayoutParams.MATCH_PARENT,
                WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY,
                WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN or
                    WindowManager.LayoutParams.FLAG_LAYOUT_NO_LIMITS,
                PixelFormat.TRANSLUCENT
            ).apply {
                gravity = Gravity.TOP or Gravity.START
            }

            windowManager?.addView(view, params)
            overlayView = view
            isOverlayShown = true

            Log.d(TAG, "Overlay shown for: $appName")

            // Notify Flutter so it can update UI state if needed
            methodChannel?.invokeMethod("onOverlayShown", blockedPackage)

        } catch (e: Exception) {
            Log.e(TAG, "Error showing overlay: ${e.message}", e)
        }
    }

    fun hideOverlayInternal() {
        if (!isOverlayShown) return
        try {
            overlayView?.let { windowManager?.removeView(it) }
            overlayView = null
            isOverlayShown = false
            Log.d(TAG, "Overlay hidden")
            methodChannel?.invokeMethod("onOverlayHidden", null)
        } catch (e: Exception) {
            Log.e(TAG, "Error hiding overlay: ${e.message}", e)
        }
    }

    /**
     * Launches RepScroll's exercise screen.
     * This is triggered by a user tap on the overlay button, so it is considered a
     * user gesture and is allowed to start an Activity on Android 14+/16+.
     */
    private fun launchExerciseScreen() {
        try {
            val intent = Intent(applicationContext, MainActivity::class.java).apply {
                action = "open_exercise"
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                addFlags(Intent.FLAG_ACTIVITY_REORDER_TO_FRONT)
            }
            startActivity(intent)
            Log.d(TAG, "Launched exercise screen")
        } catch (e: Exception) {
            Log.e(TAG, "Error launching exercise screen: ${e.message}", e)
        }
    }

    // ─── Notification ────────────────────────────────────────────────────────

    private fun createNotificationChannel() {
        val channel = NotificationChannel(
            NOTIFICATION_CHANNEL_ID,
            NOTIFICATION_CHANNEL_NAME,
            NotificationManager.IMPORTANCE_LOW // Low = no sound, no pop-up
        ).apply {
            description = "Tracks app usage in background"
            setShowBadge(false)
        }
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        nm.createNotificationChannel(channel)
    }

    private fun buildNotification(text: String = "Monitoring active"): Notification {
        // Tapping the notification opens RepScroll dashboard
        val pendingIntent = PendingIntent.getActivity(
            this,
            0,
            Intent(this, MainActivity::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        return NotificationCompat.Builder(this, NOTIFICATION_CHANNEL_ID)
            .setContentTitle("RepScroll")
            .setContentText(text)
            .setSmallIcon(R.drawable.ic_notification_icon)
            .setOngoing(true)             // Cannot be dismissed by user
            .setOnlyAlertOnce(true)       // Never vibrate/sound on updates — silent live ticker
            .setContentIntent(pendingIntent)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setSilent(true)
            .build()
    }

    private fun updateNotificationText(text: String) {
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        nm.notify(NOTIFICATION_ID, buildNotification(text))
    }

    /** Fallback when SYSTEM_ALERT_WINDOW is not granted: high-priority notification */
    private fun sendBlockNotification(blockedPackage: String) {
        val appName = getAppLabel(blockedPackage)
        val pendingIntent = PendingIntent.getActivity(
            this, 1,
            Intent(this, MainActivity::class.java).apply {
                action = "open_exercise"
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            },
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val notification = NotificationCompat.Builder(this, NOTIFICATION_CHANNEL_ID)
            .setContentTitle("⏰ Time's Up — $appName")
            .setContentText("Tap to do pushups and earn more scroll time")
            .setSmallIcon(R.drawable.ic_notification_icon)
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setAutoCancel(true)
            .setContentIntent(pendingIntent)
            .build()

        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        nm.notify(9002, notification)
    }

    // ─── Helpers ─────────────────────────────────────────────────────────────

    private fun getAppLabel(packageName: String): String {
        return try {
            val pm = packageManager
            val info = pm.getApplicationInfo(packageName, 0)
            pm.getApplicationLabel(info).toString()
        } catch (e: Exception) {
            // Friendly fallback from package name (e.g. "com.instagram.android" → "Instagram")
            when {
                packageName.contains("instagram") -> "Instagram"
                packageName.contains("tiktok") || packageName.contains("musically") -> "TikTok"
                packageName.contains("facebook") -> "Facebook"
                packageName.contains("youtube") -> "YouTube"
                packageName.contains("twitter") -> "Twitter / X"
                packageName.contains("snapchat") -> "Snapchat"
                packageName.contains("reddit") -> "Reddit"
                else -> packageName.substringAfterLast(".").replaceFirstChar { it.uppercase() }
            }
        }
    }

    private fun gracefulStop() {
        stopPolling()
        hideOverlayInternal()
        isRunning = false
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            stopForeground(STOP_FOREGROUND_REMOVE)
        } else {
            @Suppress("DEPRECATION")
            stopForeground(true)
        }
    }
}
