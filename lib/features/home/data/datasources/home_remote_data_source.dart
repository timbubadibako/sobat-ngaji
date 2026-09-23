import 'dart:async';

import 'package:dio/dio.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/network/api_client.dart';
import '../../domain/entities/home_summary.dart';

/// Remote data source contract for the Home dashboard payload.
abstract interface class HomeRemoteDataSource {
  Future<HomeSummary> fetchHomeSummary({String? userName});
}

/// FastAPI-backed Home dashboard data source.
class BackendHomeRemoteDataSource implements HomeRemoteDataSource {
  const BackendHomeRemoteDataSource(this._client);

  final Dio _client;

  @override
  Future<HomeSummary> fetchHomeSummary({String? userName}) async {
    try {
      final homeFuture = _client.get<Map<String, dynamic>>('/home');
      final trendFuture = _fetchWeeklyTrend();
      final latestPracticeFuture = _fetchLatestPractice();

      final homeResponse = await homeFuture;
      final trendResult = await trendFuture;
      final latestPracticeResult = await latestPracticeFuture;

      return _summaryFromJson(
        homeResponse.data ?? const {},
        weeklyTrend: trendResult.data,
        latestPractice: latestPracticeResult.data,
        weeklyTrendError: trendResult.error,
        latestPracticeError: latestPracticeResult.error,
      );
    } on Object catch (error) {
      throw mapDioFailure(
        error,
        fallbackCode: 'home_load_failed',
        fallbackMessage: 'Ringkasan belum berhasil dimuat. Coba lagi sebentar.',
      );
    }
  }

  Future<({List<int> data, String? error})> _fetchWeeklyTrend() async {
    try {
      final response = await _client.get<Map<String, dynamic>>(
        '/insights/weekly',
        queryParameters: const {'timezone': 'Asia/Jakarta'},
      );
      final insight =
          response.data?['weeklyInsight'] as Map<String, dynamic>? ?? const {};
      final trend = (insight['trend'] as List<dynamic>? ?? const [])
          .map((value) {
            if (value is num) return value;
            if (value is Map<String, dynamic>) return value['score'] as num?;
            return null;
          })
          .whereType<num>()
          .map((value) => value.round().clamp(0, 100))
          .toList(growable: false);
      return (data: trend, error: null);
    } on Object {
      return (
        data: const <int>[],
        error: 'Progres mingguan belum berhasil dimuat.',
      );
    }
  }

  Future<({LatestPractice? data, String? error})> _fetchLatestPractice() async {
    try {
      final response = await _client.get<Map<String, dynamic>>(
        '/practice-sessions',
        queryParameters: const {'status': 'completed', 'limit': 1},
      );
      final items = response.data?['items'] as List<dynamic>? ?? const [];
      final item = items.whereType<Map<String, dynamic>>().firstOrNull;
      return (
        data: item == null ? null : _latestPracticeFromJson(item),
        error: null,
      );
    } on Object {
      return (data: null, error: 'Latihan terakhir belum berhasil dimuat.');
    }
  }

  HomeSummary _summaryFromJson(
    Map<String, dynamic> json, {
    required List<int> weeklyTrend,
    required LatestPractice? latestPractice,
    required String? weeklyTrendError,
    required String? latestPracticeError,
  }) {
    final dailyQira = json['dailyQira'] as Map<String, dynamic>? ?? const {};
    final greeting = json['greeting'] as Map<String, dynamic>? ?? const {};
    final weeklySnapshot =
        json['weeklySnapshot'] as Map<String, dynamic>? ?? const {};
    final continuePracticeJson =
        json['continuePractice'] as Map<String, dynamic>?;
    final recommendation = json['recommendation'] as Map<String, dynamic>?;

    return HomeSummary(
      dailyQira: DailyQira(
        id: dailyQira['id'] as String? ?? '',
        surahName: dailyQira['surahName'] as String? ?? '',
        ayahLabel: dailyQira['ayahLabel'] as String? ?? '',
        arabicText: dailyQira['arabicText'] as String? ?? '',
        translation: dailyQira['translation'] as String? ?? '',
        reciter: dailyQira['reciter'] as String? ?? 'Reference reciter',
        estimatedMinutes: dailyQira['estimatedMinutes'] as int? ?? 5,
        practiceItemId: dailyQira['practiceItemId'] as String?,
      ),
      greeting: AiGreeting(
        headline: greeting['headline'] as String? ?? 'Assalamualaikum.',
        message:
            greeting['message'] as String? ??
            'AI menyiapkan latihan yang cocok untuk hari ini.',
      ),
      weeklySnapshot: WeeklySnapshot(
        sessionsDone: weeklySnapshot['sessionsDone'] as int? ?? 0,
        sessionsTarget: weeklySnapshot['sessionsTarget'] as int? ?? 7,
        averageMatch: weeklySnapshot['averageMatch'] as int? ?? 0,
        streakDays: weeklySnapshot['streakDays'] as int? ?? 0,
      ),
      weeklyTrend: weeklyTrend,
      continuePractice: _continuePracticeFromJson(continuePracticeJson),
      latestPractice: latestPractice,
      recommendation: recommendation == null
          ? null
          : AiRecommendation(
              practiceId: recommendation['practiceId'] as String? ?? '',
              title: recommendation['title'] as String? ?? '',
              reason: recommendation['reason'] as String? ?? '',
            ),
      weeklyTrendError: weeklyTrendError,
      latestPracticeError: latestPracticeError,
    );
  }

  ContinuePractice? _continuePracticeFromJson(Map<String, dynamic>? json) {
    final practiceId = json?['practiceId'] as String?;
    if (practiceId == null || practiceId.isEmpty) return null;
    return ContinuePractice(
      practiceId: practiceId,
      surahName: json?['surahName'] as String? ?? '',
      ayahLabel: json?['ayahLabel'] as String? ?? '',
      lastMatch: json?['lastMatch'] as int? ?? 0,
    );
  }

  LatestPractice _latestPracticeFromJson(Map<String, dynamic> json) {
    return LatestPractice(
      practiceId: json['practiceItemId'] as String? ?? '',
      surahName: json['surahName'] as String? ?? '',
      ayahLabel: json['ayahLabel'] as String? ?? '',
      matchScore: json['matchScore'] as int?,
      confidenceLevel: json['confidenceLevel'] as String?,
      completedAt: json['completedAt'] as String?,
    );
  }
}

/// Mock Home API used until the backend is available.
///
/// Returns a contract-identical payload so the repository and UI need no
/// changes when the real endpoint lands.
class MockHomeRemoteDataSource implements HomeRemoteDataSource {
  const MockHomeRemoteDataSource();

  @override
  Future<HomeSummary> fetchHomeSummary({String? userName}) async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    final displayName = userName?.trim().isEmpty ?? true
        ? 'Sobat'
        : userName!.trim();

    // TODO(jrilym): Source Daily Qira and recommendation from backend contract.
    return HomeSummary(
      dailyQira: const DailyQira(
        id: 'daily_al_fatihah_4',
        surahName: 'Al-Fatihah',
        ayahLabel: 'Ayat 4 dari 7',
        arabicText: 'مَالِكِ يَوْمِ الدِّينِ',
        translation: 'Pemilik hari pembalasan.',
        reciter: 'Syaikh Mishary Rashid',
        estimatedMinutes: 5,
      ),
      greeting: AiGreeting(
        headline: 'Assalamualaikum, $displayName.',
        message:
            'AI menemukan progresmu naik pelan-pelan. Fokus hari ini huruf ض. '
            'Dengarkan referensi sekali, lalu rekam '
            'bacaanmu dengan tempo lebih tenang.',
      ),
      weeklySnapshot: const WeeklySnapshot(
        sessionsDone: 5,
        sessionsTarget: 7,
        averageMatch: 84,
        streakDays: 4,
      ),
      continuePractice: const ContinuePractice(
        practiceId: 'al_fatihah_1',
        surahName: 'Al-Fatihah',
        ayahLabel: 'Ayat 1-3',
        lastMatch: 96,
      ),
      recommendation: const AiRecommendation(
        practiceId: 'ad_dhuha_1',
        title: 'Latih Surah Ad-Dhuha',
        reason:
            'Kami menyarankan latihan ini untuk memperkuat pengucapan huruf ض '
            'dan menjaga tempo tetap stabil.',
      ),
    );
  }
}

/// Alternate mock that simulates a first-time user with no history yet.
class EmptyHomeRemoteDataSource implements HomeRemoteDataSource {
  const EmptyHomeRemoteDataSource();

  @override
  Future<HomeSummary> fetchHomeSummary({String? userName}) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    throw const AppFailure(
      code: 'home_empty',
      message: 'Belum ada ringkasan latihan. Mulai Daily Qira pertamamu.',
    );
  }
}
