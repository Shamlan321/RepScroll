import 'package:intl/intl.dart';

/// DateHelpers - common date/time utilities used across FitScroll.
/// Provides helpers for:
/// - Formatting dates (YYYY-MM-DD), times (HH:mm, HH:mm:ss)
/// - Day comparisons and boundaries (midnight, start of today/tomorrow)
/// - Convenience utilities for countdowns (mm:ss) and time-until-midnight
class DateHelpers {
  DateHelpers._(); // no instances

  /// Returns the local "now" time for convenience.
  static DateTime nowLocal() => DateTime.now();

  /// Returns the current date formatted as YYYY-MM-DD (local time).
  static String todayYyyyMmDd() => yyyymmdd(nowLocal());

  /// Formats a [DateTime] into YYYY-MM-DD (local representation).
  static String yyyymmdd(DateTime dt) {
    // Use DateFormat with local timezone context
    return DateFormat('yyyy-MM-dd').format(dt);
  }

  /// Parses a YYYY-MM-DD string into a local DateTime at 00:00:00.
  /// Returns null if the input is invalid.
  static DateTime? parseYyyyMmDd(String? s) {
    if (s == null || s.isEmpty) return null;
    try {
      final parts = s.split('-');
      if (parts.length != 3) return null;
      final year = int.parse(parts[0]);
      final month = int.parse(parts[1]);
      final day = int.parse(parts[2]);
      return DateTime(year, month, day);
    } catch (_) {
      return null;
    }
  }

  /// Returns whether two DateTimes fall on the same calendar day (local time).
  static bool isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  /// Returns true if the given date is today (local time).
  static bool isToday(DateTime dt) => isSameDay(dt, nowLocal());

  /// Parses a HH:mm string into hour/minute components.
  /// Returns [defaultHour, defaultMinute] if parsing fails.
  static List<int> parseHourMinute(String? value,
      {int defaultHour = 0, int defaultMinute = 0}) {
    if (value == null || value.isEmpty) {
      return [defaultHour, defaultMinute];
    }
    final parts = value.split(':');
    if (parts.length != 2) {
      return [defaultHour, defaultMinute];
    }
    final hour = int.tryParse(parts[0]) ?? defaultHour;
    final minute = int.tryParse(parts[1]) ?? defaultMinute;
    final safeHour = hour.clamp(0, 23);
    final safeMinute = minute.clamp(0, 59);
    return [safeHour, safeMinute];
  }

  /// Returns the most recent reset DateTime based on [resetHour] and [resetMinute].
  /// For example, if reset time is 05:00 and now is 04:00, this returns yesterday at 05:00.
  static DateTime effectiveResetDateTime({
    required DateTime now,
    required int resetHour,
    required int resetMinute,
  }) {
    final todayReset =
        DateTime(now.year, now.month, now.day, resetHour, resetMinute);
    return now.isBefore(todayReset)
        ? todayReset.subtract(const Duration(days: 1))
        : todayReset;
  }

  /// Returns the YYYY-MM-DD string for the most recent reset moment.
  static String effectiveResetDateString({
    required DateTime now,
    required int resetHour,
    required int resetMinute,
  }) {
    final resetMoment = effectiveResetDateTime(
      now: now,
      resetHour: resetHour,
      resetMinute: resetMinute,
    );
    return yyyymmdd(resetMoment);
  }

  /// Returns the DateTime for the next reset moment after [now].
  static DateTime nextResetDateTime({
    required DateTime now,
    required int resetHour,
    required int resetMinute,
  }) {
    final lastReset = effectiveResetDateTime(
      now: now,
      resetHour: resetHour,
      resetMinute: resetMinute,
    );
    return lastReset.add(const Duration(days: 1));
  }

  /// Returns the midnight (00:00:00.000) boundary of the given date (local time).
  static DateTime midnightOf(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  /// Returns the start of today (00:00:00 local time).
  static DateTime startOfTodayLocal() {
    final now = nowLocal();
    return midnightOf(now);
  }

  /// Returns the start of tomorrow (00:00:00 local time).
  static DateTime startOfTomorrowLocal() {
    final startToday = startOfTodayLocal();
    return startToday.add(const Duration(days: 1));
  }

  /// Returns the duration until midnight from the given reference time (local time).
  /// If [reference] is null, uses DateTime.now().
  static Duration untilMidnight({DateTime? reference}) {
    final ref = reference ?? nowLocal();
    final nextMidnight = DateTime(ref.year, ref.month, ref.day).add(const Duration(days: 1));
    return nextMidnight.difference(ref);
  }

  /// Returns seconds until midnight from the given reference time (local time).
  static int secondsUntilMidnight({DateTime? reference}) {
    return untilMidnight(reference: reference).inSeconds;
  }

  /// Formats a [DateTime] as HH:mm (24-hour).
  static String formatHm(DateTime dt) => DateFormat('HH:mm').format(dt);

  /// Formats a [DateTime] as HH:mm:ss (24-hour).
  static String formatHms(DateTime dt) => DateFormat('HH:mm:ss').format(dt);

  /// Formats a total number of seconds as mm:ss (always zero-padded).
  static String formatMmSs(int totalSeconds) {
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    final m = minutes.toString().padLeft(2, '0');
    final s = seconds.toString().padLeft(2, '0');
    return '$m:$s';
  }

  /// Clamps [value] to a valid progress fraction (0.0..1.0).
  /// If [max] is zero or negative, returns 0.0.
  static double clampProgress(int value, int max) {
    if (max <= 0) return 0.0;
    final clamped = value.clamp(0, max);
    return max == 0 ? 0.0 : clamped / max;
  }

  /// Returns a human label for the date compared to today, e.g. "Today", "Tomorrow", "YYYY-MM-DD".
  static String labelForDate(DateTime dt) {
    final today = startOfTodayLocal();
    final tomorrow = startOfTomorrowLocal();
    final start = midnightOf(dt);
    if (isSameDay(start, today)) return 'Today';
    if (isSameDay(start, tomorrow)) return 'Tomorrow';
    return yyyymmdd(dt);
  }
}