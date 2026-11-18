import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/network/api_client.dart';
import '../../domain/entities/weekly_insight.dart';
import '../../domain/repositories/insight_repository.dart';
import 'supabase_insight_repository.dart';

/// Backend-backed Insight repository.
class InsightRepositoryImpl implements InsightRepository {
  const InsightRepositoryImpl([this._client]);

  final Dio? _client;

  @override
  Future<WeeklyInsight> loadWeeklyInsight() async {
    try {
      final client = _client;
      if (client == null) {
        return _mockWeeklyInsight();
      }

      final response = await client.get<Map<String, dynamic>>(
        '/insights/weekly',
      );
      final weeklyInsight =
          response.data?['weeklyInsight'] as Map<String, dynamic>? ?? const {};
      return _weeklyInsightFromJson(weeklyInsight);
    } on AppFailure {
      rethrow;
    } on Object catch (error) {
      throw mapDioFailure(
        error,
        fallbackCode: 'insight_load_failed',
        fallbackMessage: 'Insight mingguan belum berhasil dimuat.',
      );
    }
  }

  WeeklyInsight _weeklyInsightFromJson(Map<String, dynamic> json) {
    final trend = json['trend'] as List<dynamic>? ?? const [];
    final activityDays = json['activityDays'] as List<dynamic>? ?? const [];
    final letterMastery = json['letterMastery'] as List<dynamic>? ?? const [];
    final recommendation =
        json['recommendation'] as Map<String, dynamic>? ?? const {};

    return WeeklyInsight(
      practiceCount: json['practiceCount'] as int? ?? 0,
      averageScore: json['averageScore'] as int? ?? 0,
      growthPercent: json['growthPercent'] as int? ?? 0,
      focusLetter: json['focusLetter'] as String? ?? '-',
      summary: json['summary'] as String? ?? '',
      weekStart: json['weekStart'] as String? ?? '',
      trend: trend.whereType<Map<String, dynamic>>().map((item) {
        return TrendDay(
          date: DateTime.tryParse(item['date'] as String? ?? '') ?? DateTime(1970),
          score: item['score'] as int? ?? 0,
          sessionCount: item['sessionCount'] as int? ?? 0,
        );
      }).toList(),
      activityDays: activityDays.whereType<Map<String, dynamic>>().map((item) {
        return ActivityDay(
          date: DateTime.tryParse(item['date'] as String? ?? '') ?? DateTime(1970),
          ayahCount: item['ayahCount'] as int? ?? 0,
          averageScore: item['averageScore'] as int? ?? 0,
          veryGoodCount: item['veryGoodCount'] as int? ?? 0,
          accuracyPoints: (item['accuracyPoints'] as num?)?.toDouble() ?? 0,
          level: item['level'] as int? ?? 0,
        );
      }).toList(),
      letterMastery: letterMastery.whereType<Map<String, dynamic>>().map((
        item,
      ) {
        return LetterMastery(
          letter: item['letter'] as String? ?? '',
          score: item['score'] as int? ?? 0,
          mistakeCount: item['mistakeCount'] as int? ?? 0,
          level: item['level'] as String? ?? 'needs_practice',
        );
      }).toList(),
      suggestion: json['suggestion'] as String? ?? '',
      recommendation: PracticeRecommendation(
        letter: recommendation['letter'] as String? ?? '',
        durationMinutes: recommendation['durationMinutes'] as int? ?? 5,
        instruction: recommendation['instruction'] as String? ?? '',
      ),
    );
  }

  WeeklyInsight _mockWeeklyInsight() {
    return WeeklyInsight(
      practiceCount: 12,
      averageScore: 78,
      growthPercent: 9,
      focusLetter: 'ض',
      weekStart: '2026-07-13',
      summary:
          'AI menemukan performa meningkat minggu ini, namun huruf ض masih sering perlu dicek.',
      trend: [
        TrendDay(date: DateTime(2026, 7, 13), score: 62, sessionCount: 1),
        TrendDay(date: DateTime(2026, 7, 14), score: 66, sessionCount: 1),
        TrendDay(date: DateTime(2026, 7, 15), score: 71, sessionCount: 2),
        TrendDay(date: DateTime(2026, 7, 16), score: 69, sessionCount: 1),
        TrendDay(date: DateTime(2026, 7, 17), score: 74, sessionCount: 2),
        TrendDay(date: DateTime(2026, 7, 18), score: 78, sessionCount: 2),
        TrendDay(date: DateTime(2026, 7, 19), score: 82, sessionCount: 3),
      ],
      activityDays: [],
      letterMastery: [
        LetterMastery(letter: 'ب', score: 88, mistakeCount: 1, level: 'good'),
        LetterMastery(letter: 'ت', score: 64, mistakeCount: 3, level: 'progressing'),
        LetterMastery(letter: 'ث', score: 38, mistakeCount: 5, level: 'needs_practice'),
        LetterMastery(letter: 'ض', score: 18, mistakeCount: 7, level: 'needs_practice'),
      ],
      suggestion: 'Latih Ad-Dhuha 5 menit dan ulangi frasa dengan tempo pelan.',
      recommendation: PracticeRecommendation(
        letter: 'ض',
        durationMinutes: 5,
        instruction: 'Ulangi frasa dengan tempo pelan.',
      ),
    );
  }
}

final insightRepositoryProvider = Provider<InsightRepository>((ref) {
  return SupabaseInsightRepository();
});
