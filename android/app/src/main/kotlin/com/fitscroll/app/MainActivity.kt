package com.fitscroll.app

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import android.content.Intent

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.fitscroll.app/overlay"
    private var flutterEngine: FlutterEngine? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        this.flutterEngine = flutterEngine
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "showOverlay" -> {
                    val intent = Intent(this, OverlayService::class.java)
                    intent.action = "SHOW"
                    startService(intent)
                    result.success(null)
                }
                "hideOverlay" -> {
                    val intent = Intent(this, OverlayService::class.java)
                    intent.action = "HIDE"
                    startService(intent)
                    result.success(null)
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

    override fun onStart() {
        super.onStart()
        handleIntent(intent)
    }

    private fun handleIntent(intent: Intent?) {
        if (intent?.getStringExtra("action") == "open_exercise") {
            // Send message to Flutter to navigate to exercise screen
            flutterEngine?.dartExecutor?.binaryMessenger?.let { messenger: io.flutter.plugin.common.BinaryMessenger ->
                MethodChannel(messenger, "com.fitscroll.app/navigation").invokeMethod("openExercise", null)
            }
        }
    }
}