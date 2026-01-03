package com.repscroll.fun;

import android.content.Context;
import android.content.Intent;
import android.util.Log;
import androidx.annotation.NonNull;
import androidx.work.Worker;
import androidx.work.WorkerParameters;

/**
 * WorkManager worker to show overlay from background.
 * WorkManager can start expedited work even when app is backgrounded.
 */
public class ShowOverlayWorker extends Worker {
    private static final String TAG = "ShowOverlayWorker";

    public ShowOverlayWorker(@NonNull Context context, @NonNull WorkerParameters workerParams) {
        super(context, workerParams);
    }

    @NonNull
    @Override
    public Result doWork() {
        try {
            Log.d(TAG, "WorkManager triggered - showing overlay");
            Context context = getApplicationContext();
            
            // Send intent to already-running overlay service to show overlay
            // Service should already be running (started when app was in foreground)
            // Using startService() sends an intent to existing service, which is allowed from background
            Intent intent = new Intent(context, OverlayService.class);
            intent.setAction("SHOW_OVERLAY");
            
            // Since service is already running, startService() just delivers the intent
            // This should work even from background
            context.startService(intent);
            
            Log.d(TAG, "Overlay show intent sent from WorkManager");
            return Result.success();
        } catch (Exception e) {
            Log.e(TAG, "Error in ShowOverlayWorker: " + e.getMessage(), e);
            // If sending intent fails, the service might have been stopped
            // In that case, we can't start it from background, so just log and return failure
            return Result.failure();
        }
    }
}

