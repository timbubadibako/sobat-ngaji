/// Weekly learning insight shown on Insight screen.
class WeeklyInsight {
  const WeeklyInsight({
    required this.practiceCount,
    required this.averageScore,
    required this.growthPercent,
    required this.focusLetter,
    required this.summary,
    required this.trend,
    required this.letterMastery,
    required this.suggestion,
    required this.weekStart,
    required this.activityDays,
    required this.recommendation,
  });

  final int practiceCount;
  final int averageScore;
  final int growthPercent;
  final String focusLetter;
  final String summary;
  final String weekStart;
  final List<TrendDay> trend;
  final List<ActivityDay> activityDays;
  final List<LetterMastery> letterMastery;
  final String suggestion;
  final PracticeRecommendation recommendation;
}

class TrendDay {
  const TrendDay({required this.date, required this.score, required this.sessionCount});
  final DateTime date;
  final int score;
  final int sessionCount;
}

class ActivityDay {
  const ActivityDay({
    required this.date,
    required this.ayahCount,
    required this.averageScore,
    required this.veryGoodCount,
    required this.accuracyPoints,
    required this.level,
  });
  final DateTime date;
  final int ayahCount;
  final int averageScore;
  final int veryGoodCount;
  final double accuracyPoints;
  final int level;
}

class PracticeRecommendation {
  const PracticeRecommendation({
    required this.letter,
    required this.durationMinutes,
    required this.instruction,
  });
  final String letter;
  final int durationMinutes;
  final String instruction;
}

/// Mastery score for one Arabic letter.
class LetterMastery {
  const LetterMastery({
    required this.letter,
    required this.score,
    required this.mistakeCount,
    required this.level,
  });

  final String letter;
  final int score;
  final int mistakeCount;
  final String level;
}
