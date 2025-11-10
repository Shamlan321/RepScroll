package com.fitscroll.app;

import android.content.Context;
import android.content.Intent;
import android.os.Build;

/**
 * Helper class to start/stop overlay service from anywhere in the app,
 * including from background when the app is not in foreground.
 */
public class OverlayHelper {
    
    /**
     * Start the overlay service using application context.
     * This works even when the app is in the background.
     */
    public static void startOverlayService(Context context) {
        try {
            android.util.Log.d("OverlayHelper", "Starting overlay service");
            Context appContext = context.getApplicationContext();
            Intent intent = new Intent(appContext, OverlayService.class);
            intent.setAction("SHOW_OVERLAY");
            
            // Use startForegroundService() to allow starting from background on Android 12+
            // The service will call startForeground() in onStartCommand()
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                appContext.startForegroundService(intent);
            } else {
                appContext.startService(intent);
            }
            android.util.Log.d("OverlayHelper", "Overlay service start requested");
        } catch (Exception e) {
            android.util.Log.e("OverlayHelper", "Error starting overlay service: " + e.getMessage(), e);
        }
    }
    
    /**
     * Stop the overlay service using application context.
     */
    public static void stopOverlayService(Context context) {
        Context appContext = context.getApplicationContext();
        Intent intent = new Intent(appContext, OverlayService.class);
        appContext.stopService(intent);
    }
}

