import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/errors/app_failure.dart';
import '../../domain/entities/home_summary.dart';
import 'home_remote_data_source.dart';

/// Production Supabase-backed Home Dashboard Data Source.
/// Aggregates real user recitation stats from `page_sessions`, `profiles`, and `practice_items`.
class SupabaseHomeRemoteDataSource implements HomeRemoteDataSource {
  SupabaseHomeRemoteDataSource([SupabaseClient? client])
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  @override
  Future<HomeSummary> fetchHomeSummary({String? userName}) async {
    final user = _client.auth.currentUser;
    final userId = user?.id;

    // 1. Fetch Daily Qira from real `practice_items`
    final dailyItems = await _client
        .from('practice_items')
        .select()
        .eq('is_daily', true)
        .order('id')
        .limit(1);

    final dailyList = dailyItems as List<dynamic>;
    if (dailyList.isEmpty) {
      throw const AppFailure(
        code: 'daily_qira_not_found',
        message: 'Katalog latihan harian belum tersedia di database.',
      );
    }

    final dailyItem = dailyList.first as Map<String, dynamic>;
    final dailyQira = DailyQira(
      id: dailyItem['id'] as String,
      surahName: dailyItem['surah_name'] as String,
      ayahLabel: dailyItem['ayah_label'] as String,
      arabicText: dailyItem['arabic_text'] as String,
      translation: dailyItem['translation'] as String,
      reciter: dailyItem['reciter'] as String,
      estimatedMinutes: dailyItem['estimated_minutes'] as int? ?? 5,
      practiceItemId: dailyItem['id'] as String,
    );

    // 2. Fetch User Profile & Streak
    int streakDays = 0;
    String displayName = userName ?? 'Santri';

    if (userId != null) {
      final profile = await _client
          .from('profiles')
          .select()
          .eq('id', userId)
          .maybeSingle();

      if (profile != null) {
        streakDays = profile['streak_count'] as int? ?? 0;
        final profileName = profile['name'] as String?;
        if (profileName != null && profileName.isNotEmpty) {
          displayName = profileName;
        }
      }
    }

    // 3. Aggregate real completed recitation sessions
    List<int> weeklyTrend = const [];
    int sessionsDone = 0;
    int averageMatch = 0;
    LatestPractice? latestPractice;

    if (userId != null) {
      final recentSessions = await _client
          .from('page_sessions')
          .select()
          .eq('user_id', userId)
          .eq('status', 'completed')
          .order('completed_at', ascending: false)
          .limit(10);

      final list = (recentSessions as List<dynamic>).whereType<Map<String, dynamic>>().toList();
      if (list.isNotEmpty) {
        sessionsDone = list.length;
        final scores = list.map((s) => (s['composite_score'] as num?)?.round() ?? 0).toList();
        averageMatch = (scores.reduce((a, b) => a + b) / scores.length).round();
        weeklyTrend = scores.take(7).toList();

        final latest = list.first;
        latestPractice = LatestPractice(
          practiceId: latest['id'] as String? ?? 'session_latest',
          surahName: 'Halaman ${latest['page_number']}',
          ayahLabel: '${latest['elapsed_seconds']} detik',
          matchScore: latest['composite_score'] as int? ?? 0,
          confidenceLevel: 'High',
          completedAt: latest['completed_at'] as String?,
        );
      }
    }

    // 4. Query Real Weak Letters from `page_failed_words`
    String focusLetter = 'ض';
    String recReason = 'Akurasi fonem pada istithalah huruf ض perlu pemantapan tempo.';

    if (userId != null) {
      try {
        final failedRes = await _client
            .from('page_failed_words')
            .select('weak_letter')
            .not('weak_letter', 'is', null)
            .limit(20);

        final failedLetters = (failedRes as List<dynamic>)
            .whereType<Map<String, dynamic>>()
            .map((r) => r['weak_letter'] as String?)
            .whereType<String>()
            .where((l) => l.trim().isNotEmpty)
            .toList();

        if (failedLetters.isNotEmpty) {
          focusLetter = failedLetters.first;
          recReason =
              'Evaluasi audio mencatat artikulasi huruf $focusLetter perlu dimantapkan pada makhrajnya.';
        }
      } catch (_) {
        // Fallback gracefully on query error
      }
    }

    return HomeSummary(
      dailyQira: dailyQira,
      greeting: AiGreeting(
        headline: 'Assalamualaikum, $displayName!',
        message: 'Lanjutkan tilawah dan mantapkan makharijul huruf hari ini.',
      ),
      weeklySnapshot: WeeklySnapshot(
        sessionsDone: sessionsDone,
        sessionsTarget: 7,
        averageMatch: averageMatch,
        streakDays: streakDays,
      ),
      weeklyTrend: weeklyTrend,
      continuePractice: null,
      latestPractice: latestPractice,
      recommendation: AiRecommendation(
        practiceId: 'an_naba_1',
        title: 'Latihan Huruf Lemah: $focusLetter',
        reason: recReason,
      ),
    );
  }
}
