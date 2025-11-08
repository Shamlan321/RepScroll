package com.fitscroll.app

import android.app.ActivityManager
import android.app.Service
import android.content.Context
import android.content.Intent
import android.graphics.PixelFormat
import android.os.Build
import android.os.IBinder
import android.view.LayoutInflater
import android.view.View
import android.view.WindowManager
import android.content.Context.LAYOUT_INFLATER_SERVICE
import android.widget.Button
import android.os.Handler
import android.os.Looper

class OverlayService : Service() {

    private lateinit var windowManager: WindowManager
    private var overlayView: View? = null
    private val handler = Handler(Looper.getMainLooper())
    private val instagramPackage = "com.instagram.android"
    private var checkRunnable: Runnable? = null

    override fun onBind(intent: Intent?): IBinder? {
        return null
    }

    override fun onCreate() {
        super.onCreate()
        windowManager = getSystemService(Context.WINDOW_SERVICE) as WindowManager
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == "SHOW") {
            showOverlay()
        } else if (intent?.action == "HIDE") {
            hideOverlay()
        }
        return START_NOT_STICKY
    }

    private fun isInstagramForeground(): Boolean {
        try {
            val activityManager = getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
            val runningTasks = activityManager.getRunningTasks(1)
            if (runningTasks.isNotEmpty()) {
                val topActivity = runningTasks[0].topActivity
                return topActivity?.packageName == instagramPackage
            }
        } catch (e: Exception) {
            // Fallback: try alternative method for newer Android versions
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
                try {
                    val activityManager = getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
                    val runningAppProcesses = activityManager.runningAppProcesses
                    runningAppProcesses?.forEach { processInfo ->
                        if (processInfo.importance == ActivityManager.RunningAppProcessInfo.IMPORTANCE_FOREGROUND) {
                            if (processInfo.pkgList.contains(instagramPackage)) {
                                return true
                            }
                        }
                    }
                } catch (e2: Exception) {
                    // If we can't check, assume Instagram is active (safer to show overlay)
                    return true
                }
            }
        }
        return false
    }

    private fun startCheckingInstagram() {
        checkRunnable = object : Runnable {
            override fun run() {
                if (overlayView != null) {
                    if (!isInstagramForeground()) {
                        // Instagram is not in foreground, hide overlay
                        hideOverlay()
                    } else {
                        // Continue checking
                        handler.postDelayed(this, 500)
                    }
                }
            }
        }
        handler.postDelayed(checkRunnable!!, 500)
    }

    private fun stopCheckingInstagram() {
        checkRunnable?.let { handler.removeCallbacks(it) }
        checkRunnable = null
    }

    private fun showOverlay() {
        // Only show if Instagram is in foreground
        if (!isInstagramForeground()) {
            return
        }

        if (overlayView == null) {
            val inflater = getSystemService(LAYOUT_INFLATER_SERVICE) as LayoutInflater
            overlayView = inflater.inflate(R.layout.overlay_block, null)

            // Set up "Do PushUps" button
            val pushupsButton = overlayView?.findViewById<Button>(R.id.btn_do_pushups)
            pushupsButton?.setOnClickListener {
                // Launch exercise screen via intent
                val intent = Intent(this, MainActivity::class.java).apply {
                    flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
                    putExtra("action", "open_exercise")
                }
                startActivity(intent)
                hideOverlay()
            }

            val params = WindowManager.LayoutParams(
                WindowManager.LayoutParams.MATCH_PARENT,
                WindowManager.LayoutParams.MATCH_PARENT,
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O)
                    WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
                else
                    WindowManager.LayoutParams.TYPE_PHONE,
                WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN or
                        WindowManager.LayoutParams.FLAG_LAYOUT_NO_LIMITS,
                PixelFormat.TRANSLUCENT
            )

            windowManager.addView(overlayView, params)
            startCheckingInstagram()
        }
    }

    private fun hideOverlay() {
        if (overlayView != null) {
            stopCheckingInstagram()
            windowManager.removeView(overlayView)
            overlayView = null
        }
    }

    override fun onDestroy() {
        super.onDestroy()
        stopCheckingInstagram()
        hideOverlay()
    }
}

