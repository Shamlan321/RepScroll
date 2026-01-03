package com.repscroll.`fun`

import android.content.Context
import android.content.SharedPreferences
import android.util.Log
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale

/**
 * Manages time balance and daily reset natively.
 * This ensures time is deducted and reset even if the Flutter engine is killed.
 */
object TimeBankManager {
    private const val TAG = "TimeBankManager"
    private const val PREFS_NAME = "FlutterSharedPreferences" // Default Flutter prefs
    private const val KEY_BALANCE_SECONDS = "flutter.time_balance_seconds" // Flutter adds "flutter." prefix
    private const val KEY_DAILY_LIMIT = "flutter.daily_limit_minutes"
    private const val KEY_LAST_RESET_DATE = "flutter.last_reset_date"
    private const val KEY_DAILY_RESET_TIME = "flutter.daily_reset_time"

    private fun getPrefs(context: Context): SharedPreferences {
        return context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
    }

    /**
     * Get current balance in seconds
     */
    fun getBalanceSeconds(context: Context): Long {
        return getPrefs(context).getLong(KEY_BALANCE_SECONDS, 0)
    }

    /**
     * Deduct one second from the balance.
     * Returns true if time was deducted, false if balance is already 0.
     */
    fun deductSecond(context: Context): Boolean {
        val prefs = getPrefs(context)
        val currentSeconds = prefs.getLong(KEY_BALANCE_SECONDS, 0)
        
        if (currentSeconds <= 0) {
            return false
        }
        
        prefs.edit().putLong(KEY_BALANCE_SECONDS, currentSeconds - 1).apply()
        return true
    }

    /**
     * Check if daily reset is needed and perform it if so.
     */
    fun checkDailyReset(context: Context) {
        val prefs = getPrefs(context)
        val lastResetDate = prefs.getString(KEY_LAST_RESET_DATE, "")
        val currentDate = getCurrentDateString()
        
        // If dates don't match, we might need a reset
        if (lastResetDate != currentDate) {
            // Check if we've passed the reset time for today
            if (shouldReset(context)) {
                performDailyReset(context, currentDate)
            }
        }
    }

    private fun shouldReset(context: Context): Boolean {
        val prefs = getPrefs(context)
        val resetTimeStr = prefs.getString(KEY_DAILY_RESET_TIME, "00:00") ?: "00:00"
        
        val parts = resetTimeStr.split(":")
        val resetHour = parts.getOrNull(0)?.toIntOrNull() ?: 0
        val resetMinute = parts.getOrNull(1)?.toIntOrNull() ?: 0
        
        val now = Calendar.getInstance()
        val currentHour = now.get(Calendar.HOUR_OF_DAY)
        val currentMinute = now.get(Calendar.MINUTE)
        
        // Simple check: if current time is after reset time
        // Note: This logic assumes checkDailyReset is called frequently.
        // For a more robust "effective reset time" logic similar to Dart, 
        // we'd need more complex date math, but this suffices for "reset at midnight" usually.
        if (currentHour > resetHour || (currentHour == resetHour && currentMinute >= resetMinute)) {
            return true
        }
        
        return false
    }

    private fun performDailyReset(context: Context, dateString: String) {
        val prefs = getPrefs(context)
        val dailyLimitMinutes = prefs.getLong(KEY_DAILY_LIMIT, 60) // Default 60 mins
        val newBalanceSeconds = dailyLimitMinutes * 60
        
        prefs.edit()
            .putLong(KEY_BALANCE_SECONDS, newBalanceSeconds)
            .putString(KEY_LAST_RESET_DATE, dateString)
            .apply()
            
        Log.d(TAG, "Performed daily reset to $dailyLimitMinutes minutes for date $dateString")
    }

    private fun getCurrentDateString(): String {
        val sdf = SimpleDateFormat("yyyy-MM-dd", Locale.US)
        return sdf.format(Date())
    }
}
