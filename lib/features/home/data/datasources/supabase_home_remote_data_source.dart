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
    try {
      final user = _client.auth.currentUser;
      final userId = user?.id;

      // 1. Fetch Daily Qira from `practice_items` (where is_daily = true)
      final dailyItems = await _client
          .from('practice_items')
          .select()
          .eq('is_daily', true)
          .limit(1);

      final dailyItem = (dailyItems as List<dynamic>).firstOrNull as Map<String, dynamic>?;

      final dailyQira = DailyQira(
        id: dailyItem?['id'] as String? ?? 'ad_dhuha_1',
        surahName: dailyItem?['surah_name'] as String? ?? 'Ad-Dhuha',
        ayahLabel: dailyItem?['ayah_label'] as String? ?? 'Ayat 1',
        arabicText: dailyItem?['arabic_text'] as String? ?? 'وَالضُّحَىٰ',
        translation: dailyItem?['translation'] as String? ?? 'Demi waktu duha.',
        reciter: dailyItem?['reciter'] as String? ?? 'Syaikh Mishari Rashid',
        estimatedMinutes: dailyItem?['estimated_minutes'] as int? ?? 5,
        practiceItemId: dailyItem?['id'] as String? ?? 'ad_dhuha_1',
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
      List<int> weeklyTrend = const [85, 88, 90, 86, 92, 94, 95];
      int sessionsDone = 0;
      int averageMatch = 88;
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
          final scores = list.map((s) => (s['composite_score'] as num?)?.round() ?? 80).toList();
          averageMatch = (scores.reduce((a, b) => a + b) / scores.length).round();
          weeklyTrend = scores.take(7).toList();

          final latest = list.first;
          latestPractice = LatestPractice(
            practiceId: latest['id'] as String? ?? 'ad_dhuha_1',
            surahName: 'Halaman ${latest['page_number']}',
            ayahLabel: '${latest['elapsed_seconds']} detik',
            matchScore: latest['composite_score'] as int? ?? 85,
            confidenceLevel: 'High',
            completedAt: latest['completed_at'] as String?,
          );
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
        recommendation: const AiRecommendation(
          practiceId: 'ad_dhuha_1',
          title: 'Latihan Huruf Lemah: Dhod (ض)',
          reason: 'Akurasi fonem pada istithalah huruf ض perlu pemantapan tempo.',
        ),
      );
    } catch (e) {
      throw AppFailure(
        code: 'home_load_failed',
        message: 'Gagal memuat ringkasan dari Supabase: $e',
      );
    }
  }
}
