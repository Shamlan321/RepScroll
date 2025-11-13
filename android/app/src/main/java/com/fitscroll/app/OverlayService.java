package com.fitscroll.app;

import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.Service;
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
import android.widget.LinearLayout;
import android.widget.TextView;
import androidx.annotation.Nullable;
import androidx.core.app.NotificationCompat;

public class OverlayService extends Service {
    private static final String TAG = "OverlayService";
    private static final String CHANNEL_ID = "overlay_channel";
    private static final int NOTIFICATION_ID = 2;
    private WindowManager windowManager;
    private View overlayView;
    private Handler handler;
    private Runnable checkForegroundRunnable;
    private boolean isMonitoring = false;
    private String currentBlockedAppPackage = "com.instagram.android"; // Default to Instagram for backward compatibility

    @Override
    public void onCreate() {
        super.onCreate();
        handler = new Handler(Looper.getMainLooper());
    }

    @Override
    public int onStartCommand(Intent intent, int flags, int startId) {
        // Always start as foreground service (required for Android 8.0+)
        startForegroundService();
        
        // Handle different actions
        String action = intent != null ? intent.getAction() : null;
        if ("SHOW_OVERLAY".equals(action)) {
            // Get package name from intent if provided
            String packageName = intent != null ? intent.getStringExtra("packageName") : null;
            if (packageName != null) {
                currentBlockedAppPackage = packageName;
            }
            showOverlayIfNotShowing();
            // Don't start monitoring - Flutter's Accessibility Service handles foreground detection
            // The overlay should only be hidden when explicitly requested by Flutter
        } else if ("HIDE_OVERLAY".equals(action)) {
            hideOverlay();
            stopMonitoringForegroundApp();
        } else {
            // Default: keep service running but don't show overlay yet
            // Overlay will be shown when explicitly requested
        }
        
        return START_STICKY;
    }
    
    private void showOverlayIfNotShowing() {
        if (overlayView == null) {
            showOverlay();
        }
    }
    
    private void hideOverlay() {
        if (overlayView != null && windowManager != null) {
            try {
                windowManager.removeView(overlayView);
                android.util.Log.d(TAG, "Overlay hidden");
            } catch (Exception e) {
                android.util.Log.e(TAG, "Error hiding overlay: " + e.getMessage(), e);
            }
            overlayView = null;
        }
        stopMonitoringForegroundApp();
    }
    
    private void startMonitoringForegroundApp() {
        if (isMonitoring) return;
        isMonitoring = true;
        
        checkForegroundRunnable = new Runnable() {
            @Override
            public void run() {
                if (!isMonitoring || overlayView == null) return;
                
                    // Check if blocked app is still in foreground
                    if (!isBlockedAppInForeground()) {
                        android.util.Log.d(TAG, "Blocked app no longer in foreground, hiding overlay");
                        hideOverlay();
                        // Notify Flutter that overlay was hidden
                        notifyOverlayHidden();
                    } else {
                    // Continue monitoring
                    handler.postDelayed(this, 1000); // Check every second
                }
            }
        };
        
        // Start checking after a short delay
        handler.postDelayed(checkForegroundRunnable, 1000);
    }
    
    private void stopMonitoringForegroundApp() {
        isMonitoring = false;
        if (checkForegroundRunnable != null && handler != null) {
            handler.removeCallbacks(checkForegroundRunnable);
        }
    }
    
    private boolean isBlockedAppInForeground() {
        try {
            // Use UsageStatsManager which we have permission for (PACKAGE_USAGE_STATS)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP_MR1) {
                android.app.usage.UsageStatsManager usageStatsManager = (android.app.usage.UsageStatsManager) 
                    getSystemService(android.content.Context.USAGE_STATS_SERVICE);
                
                if (usageStatsManager != null) {
                    long time = System.currentTimeMillis();
                    // Get usage stats for the last 5 seconds
                    java.util.List<android.app.usage.UsageStats> stats = usageStatsManager.queryUsageStats(
                        android.app.usage.UsageStatsManager.INTERVAL_BEST,
                        time - 5000,
                        time
                    );
                    
                    if (stats != null && !stats.isEmpty()) {
                        // Find the app with the most recent last time used
                        android.app.usage.UsageStats mostRecent = null;
                        for (android.app.usage.UsageStats usageStats : stats) {
                            if (mostRecent == null || usageStats.getLastTimeUsed() > mostRecent.getLastTimeUsed()) {
                                mostRecent = usageStats;
                            }
                        }
                        
                        if (mostRecent != null) {
                            String packageName = mostRecent.getPackageName();
                            android.util.Log.d(TAG, "Foreground app detected: " + packageName);
                            
                            // Exclude our own app - if our app is foreground, it might be because
                            // we launched it from the overlay, but the blocked app is still the underlying app
                            if (packageName.equals(getPackageName())) {
                                android.util.Log.d(TAG, "Our app detected as foreground, assuming blocked app is still active");
                                return true; // Assume blocked app is still active if our app is foreground
                            }
                            
                            // Exclude launcher/home screen apps
                            if (isLauncherApp(packageName)) {
                                android.util.Log.d(TAG, "Launcher app detected, blocked app is not in foreground");
                                return false;
                            }
                            
                            return currentBlockedAppPackage.equals(packageName);
                        }
                    }
                }
            }
            
            // Fallback: use ActivityManager for older Android versions
            android.app.ActivityManager am = (android.app.ActivityManager) getSystemService(android.content.Context.ACTIVITY_SERVICE);
            if (am != null && Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP_MR1) {
                try {
                    java.util.List<android.app.ActivityManager.RunningTaskInfo> tasks = am.getRunningTasks(1);
                    if (tasks != null && !tasks.isEmpty()) {
                        String topActivity = tasks.get(0).topActivity.getPackageName();
                        // Exclude our own app
                        if (topActivity.equals(getPackageName())) {
                            return true; // Assume blocked app is still active
                        }
                        return currentBlockedAppPackage.equals(topActivity);
                    }
                } catch (SecurityException e) {
                    android.util.Log.w(TAG, "Cannot use getRunningTasks, permission not granted");
                }
            }
            
            // If we can't determine, assume blocked app is still in foreground
            // This prevents overlay from hiding when we can't determine the state
            return true;
        } catch (Exception e) {
            android.util.Log.e(TAG, "Error checking foreground app: " + e.getMessage(), e);
            // On error, assume blocked app is still in foreground to keep overlay visible
            return true;
        }
    }
    
    private boolean isLauncherApp(String packageName) {
        if (packageName == null) return false;
        String pkgLower = packageName.toLowerCase();
        // Common launcher package patterns
        return pkgLower.contains("launcher") ||
               pkgLower.contains("home") ||
               pkgLower.contains("nexuslauncher") ||
               pkgLower.contains("trebuchet") ||
               pkgLower.contains("nova") ||
               pkgLower.contains("action") ||
               pkgLower.contains("apex") ||
               pkgLower.contains("adw") ||
               pkgLower.contains("holo") ||
               pkgLower.contains("smart") ||
               pkgLower.contains("go") ||
               pkgLower.contains("miui") ||
               pkgLower.contains("oneui") ||
               pkgLower.contains("oxygen") ||
               pkgLower.contains("coloros") ||
               pkgLower.contains("funtouch") ||
               pkgLower.contains("emui");
    }
    
    private void notifyOverlayHidden() {
        // Send broadcast to notify Flutter that overlay was hidden
        Intent intent = new Intent("com.fitscroll.app.OVERLAY_HIDDEN");
        intent.setPackage(getPackageName());
        sendBroadcast(intent);
    }
    
    private void startForegroundService() {
        createNotificationChannel();
        
        Notification notification = new NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle("FitScroll Overlay Active")
            .setContentText("Blocking Instagram access")
            .setSmallIcon(android.R.drawable.ic_dialog_info)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setOngoing(true)
            .build();
        
        // On Android 14+, we need to pass the service type explicitly
        // The value 0x40000000 is what Android uses for "specialUse" in manifest
        if (Build.VERSION.SDK_INT >= 34) {
            // Use reflection to call Service.startForeground(int, Notification, int) which exists on API 34+
            try {
                java.lang.reflect.Method method = Service.class.getMethod(
                    "startForeground",
                    int.class,
                    Notification.class,
                    int.class
                );
                // 0x40000000 is the value for FOREGROUND_SERVICE_TYPE_SPECIAL_USE
                method.invoke(this, NOTIFICATION_ID, notification, 0x40000000);
                android.util.Log.d(TAG, "Started foreground service with type 0x40000000");
            } catch (Exception e) {
                android.util.Log.e(TAG, "Failed to call startForeground with type: " + e.getMessage(), e);
                // Fallback to regular startForeground
                startForeground(NOTIFICATION_ID, notification);
            }
        } else {
            startForeground(NOTIFICATION_ID, notification);
        }
    }

    private void createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            NotificationChannel channel = new NotificationChannel(
                CHANNEL_ID,
                "FitScroll Overlay",
                NotificationManager.IMPORTANCE_LOW
            );
            channel.setDescription("Notification for overlay blocking service");
            NotificationManager manager = getSystemService(NotificationManager.class);
            if (manager != null) {
            manager.createNotificationChannel(channel);
            }
        }
    }

    private void showOverlay() {
        try {
            // Remove existing overlay if any
            if (overlayView != null && windowManager != null) {
                try {
                    windowManager.removeView(overlayView);
                } catch (Exception e) {
                    // Ignore if view was already removed
                }
                overlayView = null;
            }
            
        windowManager = (WindowManager) getSystemService(WINDOW_SERVICE);
            if (windowManager == null) {
                android.util.Log.e(TAG, "WindowManager is null, cannot show overlay");
                return;
            }
        
        // Create overlay layout
        overlayView = createOverlayView();
        
        // Set window parameters for fullscreen blocking overlay
        int layoutFlag = Build.VERSION.SDK_INT >= Build.VERSION_CODES.O
            ? WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
            : WindowManager.LayoutParams.TYPE_PHONE;

        WindowManager.LayoutParams params = new WindowManager.LayoutParams(
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.MATCH_PARENT,
            layoutFlag,
                // FLAG_NOT_FOCUSABLE: Don't take keyboard focus, but allow touch events
                // Remove FLAG_NOT_TOUCH_MODAL to make overlay modal (block touches behind it)
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE |
            WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN |
            WindowManager.LayoutParams.FLAG_FULLSCREEN,
            PixelFormat.TRANSLUCENT
        );
            
            // Set high z-order to ensure overlay appears on top
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP_MR1) {
                params.type = layoutFlag;
            }
        
        params.gravity = Gravity.TOP | Gravity.START;
            params.x = 0;
            params.y = 0;
            
            // Add overlay view
        windowManager.addView(overlayView, params);
            android.util.Log.d(TAG, "Overlay displayed successfully");
        } catch (Exception e) {
            android.util.Log.e(TAG, "Error showing overlay: " + e.getMessage(), e);
        }
    }

    private View createOverlayView() {
        LinearLayout layout = new LinearLayout(this);
        layout.setOrientation(LinearLayout.VERTICAL);
        layout.setBackgroundColor(Color.parseColor("#0A0A0A")); // RepScroll dark background
        layout.setGravity(Gravity.CENTER);
        layout.setPadding(24, 64, 24, 64);

        // Lock Icon with glow effect
        LinearLayout iconContainer = new LinearLayout(this);
        iconContainer.setOrientation(LinearLayout.VERTICAL);
        iconContainer.setGravity(Gravity.CENTER);
        
        // Glow effect (simulated with background)
        android.widget.FrameLayout glowContainer = new android.widget.FrameLayout(this);
        glowContainer.setLayoutParams(new LinearLayout.LayoutParams(
            android.view.ViewGroup.LayoutParams.WRAP_CONTENT,
            android.view.ViewGroup.LayoutParams.WRAP_CONTENT
        ));
        
        // Glow background
        View glowView = new View(this);
        glowView.setLayoutParams(new android.widget.FrameLayout.LayoutParams(200, 200));
        glowView.setBackgroundColor(Color.parseColor("#FF4444"));
        glowView.setAlpha(0.4f);
        // Blur effect simulation with rounded background
        android.graphics.drawable.GradientDrawable glowDrawable = new android.graphics.drawable.GradientDrawable();
        glowDrawable.setShape(android.graphics.drawable.GradientDrawable.OVAL);
        glowDrawable.setColor(Color.parseColor("#66FF4444"));
        glowView.setBackground(glowDrawable);
        glowContainer.addView(glowView);
        
        // Icon container
        LinearLayout iconInner = new LinearLayout(this);
        iconInner.setOrientation(LinearLayout.VERTICAL);
        iconInner.setGravity(Gravity.CENTER);
        iconInner.setPadding(32, 32, 32, 32);
        android.graphics.drawable.GradientDrawable iconBg = new android.graphics.drawable.GradientDrawable();
        iconBg.setShape(android.graphics.drawable.GradientDrawable.RECTANGLE);
        iconBg.setCornerRadius(24);
        iconBg.setColor(Color.parseColor("#33FF4444"));
        iconInner.setBackground(iconBg);
        
        android.widget.ImageView lockIcon = new android.widget.ImageView(this);
        lockIcon.setImageResource(android.R.drawable.ic_lock_lock);
        lockIcon.setColorFilter(Color.parseColor("#FF4444"));
        android.view.ViewGroup.LayoutParams iconParams = new LinearLayout.LayoutParams(96, 96);
        lockIcon.setLayoutParams(iconParams);
        iconInner.addView(lockIcon);
        
        android.widget.FrameLayout.LayoutParams iconFrameParams = new android.widget.FrameLayout.LayoutParams(
            android.view.ViewGroup.LayoutParams.WRAP_CONTENT,
            android.view.ViewGroup.LayoutParams.WRAP_CONTENT
        );
        iconFrameParams.gravity = Gravity.CENTER;
        iconInner.setLayoutParams(iconFrameParams);
        glowContainer.addView(iconInner);
        
        iconContainer.addView(glowContainer);
        layout.addView(iconContainer);

        // Title
        TextView title = new TextView(this);
        title.setText("Time's Up!");
        title.setTextColor(Color.WHITE);
        title.setTextSize(40);
        title.setTypeface(android.graphics.Typeface.create("sans-serif", android.graphics.Typeface.BOLD));
        title.setGravity(Gravity.CENTER);
        title.setPadding(0, 32, 0, 16);
        layout.addView(title);

        // Message
        TextView message = new TextView(this);
        message.setText("You've used all your Instagram time");
        message.setTextColor(Color.parseColor("#9CA3AF")); // Gray-400
        message.setTextSize(18);
        message.setGravity(Gravity.CENTER);
        message.setPadding(0, 0, 0, 48);
        layout.addView(message);

        // Button container for spacing
        LinearLayout buttonContainer = new LinearLayout(this);
        buttonContainer.setOrientation(LinearLayout.VERTICAL);
        buttonContainer.setGravity(Gravity.CENTER);
        buttonContainer.setPadding(0, 0, 0, 32);
        
        // Exercise Button (Primary - Cyan)
        Button exerciseButton = new Button(this);
        exerciseButton.setText("DO PUSHUPS TO UNLOCK");
        exerciseButton.setBackgroundColor(Color.parseColor("#00D9FF")); // Cyan
        exerciseButton.setTextColor(Color.BLACK);
        exerciseButton.setTextSize(18);
        exerciseButton.setTypeface(android.graphics.Typeface.create("sans-serif", android.graphics.Typeface.BOLD));
        exerciseButton.setPadding(40, 20, 40, 20);
        exerciseButton.setAllCaps(false);
        
        // Button styling with rounded corners
        android.graphics.drawable.GradientDrawable buttonBg = new android.graphics.drawable.GradientDrawable();
        buttonBg.setShape(android.graphics.drawable.GradientDrawable.RECTANGLE);
        buttonBg.setCornerRadius(16); // rounded-2xl
        buttonBg.setColor(Color.parseColor("#00D9FF"));
        exerciseButton.setBackground(buttonBg);
        
        LinearLayout.LayoutParams exerciseButtonParams = new LinearLayout.LayoutParams(
            LinearLayout.LayoutParams.MATCH_PARENT,
            android.view.ViewGroup.LayoutParams.WRAP_CONTENT
        );
        exerciseButtonParams.height = 64; // h-16
        exerciseButton.setLayoutParams(exerciseButtonParams);
        
        exerciseButton.setOnClickListener(v -> {
            android.util.Log.d(TAG, "Exercise button clicked - opening pushup tracker");
            // Launch the app and navigate to exercise screen
            try {
                Intent launchIntent = new Intent();
                launchIntent.setClassName(getPackageName(), "com.fitscroll.app.MainActivity");
                launchIntent.setAction(Intent.ACTION_MAIN);
                launchIntent.addCategory(Intent.CATEGORY_LAUNCHER);
                launchIntent.putExtra("action", "open_exercise");
                launchIntent.setFlags(Intent.FLAG_ACTIVITY_NEW_TASK | 
                                     Intent.FLAG_ACTIVITY_CLEAR_TOP |
                                     Intent.FLAG_ACTIVITY_SINGLE_TOP);
                startActivity(launchIntent);
                android.util.Log.d(TAG, "Launched MainActivity with exercise intent");
                
                // Hide overlay since we're opening the app
                hideOverlay();
            } catch (Exception e) {
                android.util.Log.e(TAG, "Error launching app: " + e.getMessage(), e);
            MainActivity.openExerciseScreen();
            }
        });
        buttonContainer.addView(exerciseButton);
        
        // Secondary Button (Outline)
        Button secondaryButton = new Button(this);
        secondaryButton.setText("COME BACK TOMORROW");
        secondaryButton.setTextColor(Color.parseColor("#9CA3AF")); // Gray-400
        secondaryButton.setTextSize(16);
        secondaryButton.setTypeface(android.graphics.Typeface.create("sans-serif", android.graphics.Typeface.BOLD));
        secondaryButton.setPadding(40, 15, 40, 15);
        secondaryButton.setAllCaps(false);
        
        // Outline button styling
        android.graphics.drawable.GradientDrawable outlineBg = new android.graphics.drawable.GradientDrawable();
        outlineBg.setShape(android.graphics.drawable.GradientDrawable.RECTANGLE);
        outlineBg.setCornerRadius(16);
        outlineBg.setColor(Color.TRANSPARENT);
        outlineBg.setStroke(2, Color.parseColor("#2A2A2A")); // Border
        secondaryButton.setBackground(outlineBg);
        
        LinearLayout.LayoutParams secondaryButtonParams = new LinearLayout.LayoutParams(
            LinearLayout.LayoutParams.MATCH_PARENT,
            android.view.ViewGroup.LayoutParams.WRAP_CONTENT
        );
        secondaryButtonParams.height = 56; // h-14
        secondaryButtonParams.setMargins(0, 16, 0, 0);
        secondaryButton.setLayoutParams(secondaryButtonParams);
        
        secondaryButton.setOnClickListener(v -> {
            // Close Instagram and hide overlay
            closeInstagramAndHideOverlay();
        });
        buttonContainer.addView(secondaryButton);
        
        layout.addView(buttonContainer);
        
        // Bottom Stats Card
        LinearLayout statsCard = new LinearLayout(this);
        statsCard.setOrientation(LinearLayout.VERTICAL);
        statsCard.setGravity(Gravity.CENTER);
        statsCard.setPadding(16, 16, 16, 16);
        android.graphics.drawable.GradientDrawable statsBg = new android.graphics.drawable.GradientDrawable();
        statsBg.setShape(android.graphics.drawable.GradientDrawable.RECTANGLE);
        statsBg.setCornerRadius(16);
        statsBg.setColor(Color.parseColor("#2A2A2A")); // Card background
        statsCard.setBackground(statsBg);
        
        TextView statsText = new TextView(this);
        statsText.setText("Today you earned: 💪 15 pushups = ⏱️ 30 mins | Great work! 🎉");
        statsText.setTextColor(Color.parseColor("#D1D5DB")); // Gray-300
        statsText.setTextSize(14);
        statsText.setGravity(Gravity.CENTER);
        statsCard.addView(statsText);
        
        LinearLayout.LayoutParams statsParams = new LinearLayout.LayoutParams(
            LinearLayout.LayoutParams.MATCH_PARENT,
            android.view.ViewGroup.LayoutParams.WRAP_CONTENT
        );
        statsParams.setMargins(0, 32, 0, 0);
        statsCard.setLayoutParams(statsParams);
        
        layout.addView(statsCard);

        return layout;
    }
    
    private void closeInstagramAndHideOverlay() {
        try {
            // Send home intent to minimize Instagram and go to home screen
            Intent homeIntent = new Intent(Intent.ACTION_MAIN);
            homeIntent.addCategory(Intent.CATEGORY_HOME);
            homeIntent.setFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
            startActivity(homeIntent);
            
            // Hide overlay
            hideOverlay();
            
            android.util.Log.d(TAG, "Closed Instagram and hid overlay");
        } catch (Exception e) {
            android.util.Log.e(TAG, "Error closing Instagram: " + e.getMessage(), e);
            // Still hide overlay even if closing Instagram fails
            hideOverlay();
        }
    }

    @Override
    public void onDestroy() {
        super.onDestroy();
        stopMonitoringForegroundApp();
        if (overlayView != null && windowManager != null) {
            try {
            windowManager.removeView(overlayView);
            } catch (Exception e) {
                // Ignore errors when removing view during destruction
            }
            overlayView = null;
        }
        if (handler != null) {
            handler.removeCallbacksAndMessages(null);
        }
    }

    @Nullable
    @Override
    public IBinder onBind(Intent intent) {
        return null;
    }
}
