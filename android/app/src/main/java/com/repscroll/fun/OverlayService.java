package com.repscroll.fun;

import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.app.Service;
import android.content.Context;
import android.content.Intent;
import android.graphics.Color;
import android.graphics.PixelFormat;
import android.os.Build;
import android.os.Handler;
import android.os.IBinder;
import android.os.Looper;
import android.view.Gravity;
import android.view.View;
import android.view.WindowManager;
import android.widget.Button;
import android.widget.FrameLayout;
import android.widget.ImageView;
import android.widget.LinearLayout;
import android.widget.TextView;
import android.graphics.drawable.GradientDrawable;

import androidx.core.app.NotificationCompat;

public class OverlayService extends Service {
    private WindowManager windowManager;
    private View overlayView;
    private static OverlayService instance;
    private Handler handler = new Handler(Looper.getMainLooper());
    private Runnable checkBlockedAppRunnable;
    private boolean isOverlayShown = false;

    @Override
    public void onCreate() {
        super.onCreate();
        instance = this;
        windowManager = (WindowManager) getSystemService(WINDOW_SERVICE);
        startForegroundService();
        startBlockedAppChecker();
    }

    public static void stopService() {
        if (instance != null) {
            instance.stopSelf();
        }
    }

    private void startForegroundService() {
        String channelId = "overlay_service_channel";
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            NotificationChannel channel = new NotificationChannel(
                    channelId,
                    "Overlay Service",
                    NotificationManager.IMPORTANCE_LOW
            );
            getSystemService(NotificationManager.class).createNotificationChannel(channel);
        }

        Notification notification = new NotificationCompat.Builder(this, channelId)
                .setContentTitle("RepScroll Active")
                .setContentText("Monitoring app usage...")
                .setSmallIcon(android.R.drawable.ic_lock_idle_lock)
                .build();

        startForeground(1, notification);
    }

    private void startBlockedAppChecker() {
        checkBlockedAppRunnable = new Runnable() {
            @Override
            public void run() {
                if (isOverlayShown) {
                    // Check if the current top app is still the blocked one
                    // If not, hide the overlay
                    // This logic depends on how you track the "current" blocked app
                    // For now, we rely on AccessibilityService to call hideOverlay()
                }
                handler.postDelayed(this, 1000);
            }
        };
        handler.post(checkBlockedAppRunnable);
    }

    public static void showOverlay(Context context, String appName) {
        if (instance != null) {
            instance.showOverlayInternal(appName);
        } else {
            Intent intent = new Intent(context, OverlayService.class);
            context.startService(intent);
            // Wait for service to start then show? 
            // Better to handle this via binding or static callback, but for simplicity:
            new Handler(Looper.getMainLooper()).postDelayed(() -> {
                if (instance != null) instance.showOverlayInternal(appName);
            }, 500);
        }
    }

    public static void hideOverlay() {
        if (instance != null) {
            instance.hideOverlayInternal();
        }
    }

    private void showOverlayInternal(String appName) {
        if (isOverlayShown) return;

        int layoutFlag;
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            layoutFlag = WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY;
        } else {
            layoutFlag = WindowManager.LayoutParams.TYPE_PHONE;
        }

        WindowManager.LayoutParams params = new WindowManager.LayoutParams(
                WindowManager.LayoutParams.MATCH_PARENT,
                WindowManager.LayoutParams.MATCH_PARENT,
                layoutFlag,
                WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE |
                        WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN |
                        WindowManager.LayoutParams.FLAG_FULLSCREEN,
                PixelFormat.TRANSLUCENT
        );

        overlayView = createOverlayView(appName);
        windowManager.addView(overlayView, params);
        isOverlayShown = true;
    }

    private void hideOverlayInternal() {
        if (isOverlayShown && overlayView != null) {
            windowManager.removeView(overlayView);
            overlayView = null;
            isOverlayShown = false;
        }
    }

    private View createOverlayView(String appName) {
        FrameLayout layout = new FrameLayout(this);
        layout.setBackgroundColor(Color.parseColor("#020617")); // Slate-950

        LinearLayout content = new LinearLayout(this);
        content.setOrientation(LinearLayout.VERTICAL);
        content.setGravity(Gravity.CENTER);
        
        // Lock Icon Container
        FrameLayout iconContainer = new FrameLayout(this);
        GradientDrawable iconBg = new GradientDrawable();
        iconBg.setShape(GradientDrawable.OVAL);
        iconBg.setColors(new int[]{Color.parseColor("#06B6D4"), Color.parseColor("#3B82F6")}); // Cyan to Blue
        iconContainer.setBackground(iconBg);
        
        ImageView lockIcon = new ImageView(this);
        lockIcon.setImageResource(android.R.drawable.ic_lock_lock);
        lockIcon.setColorFilter(Color.WHITE);
        
        // Add icon to container with padding
        FrameLayout.LayoutParams iconParams = new FrameLayout.LayoutParams(120, 120);
        iconParams.gravity = Gravity.CENTER;
        iconContainer.addView(lockIcon, iconParams);
        
        LinearLayout.LayoutParams containerParams = new LinearLayout.LayoutParams(200, 200);
        containerParams.bottomMargin = 50;
        content.addView(iconContainer, containerParams);

        // Title
        TextView title = new TextView(this);
        title.setText("Time's Up");
        title.setTextColor(Color.WHITE);
        title.setTextSize(32);
        title.setTypeface(android.graphics.Typeface.DEFAULT_BOLD);
        title.setGravity(Gravity.CENTER);
        content.addView(title);

        // Subtitle
        TextView subtitle = new TextView(this);
        subtitle.setText("Earn more time to use " + appName);
        subtitle.setTextColor(Color.parseColor("#94A3B8")); // Slate-400
        subtitle.setTextSize(16);
        subtitle.setGravity(Gravity.CENTER);
        subtitle.setPadding(0, 20, 0, 60);
        content.addView(subtitle);

        // Unlock Button
        Button unlockButton = new Button(this);
        unlockButton.setText("UNLOCK WITH PUSHUPS");
        unlockButton.setTextColor(Color.WHITE);
        unlockButton.setBackgroundColor(Color.TRANSPARENT);
        
        GradientDrawable btnBg = new GradientDrawable();
        btnBg.setCornerRadius(30);
        btnBg.setColor(Color.parseColor("#06B6D4")); // Cyan
        unlockButton.setBackground(btnBg);
        
        unlockButton.setOnClickListener(v -> {
            // Launch Flutter app
            Intent intent = new Intent(this, MainActivity.class);
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
            intent.putExtra("route", "/exercise");
            startActivity(intent);
            hideOverlayInternal();
        });
        
        LinearLayout.LayoutParams btnParams = new LinearLayout.LayoutParams(
            LinearLayout.LayoutParams.MATCH_PARENT, 
            140
        );
        btnParams.leftMargin = 60;
        btnParams.rightMargin = 60;
        content.addView(unlockButton, btnParams);

        FrameLayout.LayoutParams contentParams = new FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT,
                FrameLayout.LayoutParams.WRAP_CONTENT
        );
        contentParams.gravity = Gravity.CENTER;
        layout.addView(content, contentParams);

        return layout;
    }

    @Override
    public void onDestroy() {
        super.onDestroy();
        hideOverlayInternal();
        instance = null;
    }

    @Override
    public IBinder onBind(Intent intent) {
        return null;
    }
}
