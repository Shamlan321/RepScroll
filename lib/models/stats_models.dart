// Data models for statistics and achievements used throughout the app.

class DailyStats {
  final DateTime date;
  final int pushups;
  final int timeEarnedMinutes;
  final int timeUsedMinutes;

  const DailyStats({
    required this.date,
    required this.pushups,
    required this.timeEarnedMinutes,
    required this.timeUsedMinutes,
  });

  DailyStats copyWith({
    DateTime? date,
    int? pushups,
    int? timeEarnedMinutes,
    int? timeUsedMinutes,
  }) {
    return DailyStats(
      date: date ?? this.date,
      pushups: pushups ?? this.pushups,
      timeEarnedMinutes: timeEarnedMinutes ?? this.timeEarnedMinutes,
      timeUsedMinutes: timeUsedMinutes ?? this.timeUsedMinutes,
    );
  }
}

class AchievementStatus {
  final String id;
  final String title;
  final String description;
  final String emoji;
  final bool unlocked;
  final DateTime? unlockedAt;

  const AchievementStatus({
    required this.id,
    required this.title,
    required this.description,
    required this.emoji,
    required this.unlocked,
    required this.unlockedAt,
  });
}

class LifetimeStats {
  final int totalPushups;
  final int totalTimeEarnedMinutes;
  final int bestStreak;
  final int bestSessionPushups;

  const LifetimeStats({
    required this.totalPushups,
    required this.totalTimeEarnedMinutes,
    required this.bestStreak,
    required this.bestSessionPushups,
  });
}


