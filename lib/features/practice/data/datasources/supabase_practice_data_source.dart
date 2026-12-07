import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/errors/app_failure.dart';
import '../../domain/entities/practice_item.dart';
import 'practice_local_data_source.dart';

/// Supabase-backed practice catalog data source.
/// Directly fetches verified practice items & real Qari audio from PostgreSQL `practice_items`.
class SupabasePracticeDataSource implements PracticeLocalDataSource {
  SupabasePracticeDataSource([SupabaseClient? client])
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  @override
  Future<List<PracticeItem>> fetchPracticeItems() async {
    try {
      final rows = await _client
          .from('practice_items')
          .select()
          .order('surah_number', ascending: true);

      return (rows as List<dynamic>)
          .whereType<Map<String, dynamic>>()
          .map(_fromRow)
          .toList();
    } catch (e) {
      throw AppFailure(
        code: 'practice_load_failed',
        message: 'Gagal memuat katalog latihan dari Supabase.',
      );
    }
  }

  @override
  Future<PracticeItem> fetchPracticeItem(String id) async {
    try {
      final row = await _client
          .from('practice_items')
          .select()
          .eq('id', id)
          .single();

      return _fromRow(row as Map<String, dynamic>);
    } catch (e) {
      throw const AppFailure(
        code: 'practice_not_found',
        message: 'Materi latihan tidak ditemukan.',
      );
    }
  }

  @override
  Future<Set<String>> fetchCompletedPracticeIds() async {
    final user = _client.auth.currentUser;
    if (user == null) return const <String>{};

    try {
      final rows = await _client
          .from('practice_sessions')
          .select('practice_item_id')
          .eq('user_id', user.id)
          .gte('score', 75);

      return (rows as List<dynamic>)
          .whereType<Map<String, dynamic>>()
          .map((r) => r['practice_item_id'] as String?)
          .whereType<String>()
          .toSet();
    } catch (_) {
      return const <String>{};
    }
  }

  PracticeItem _fromRow(Map<String, dynamic> json) {
    final tags = (json['tags'] as List<dynamic>?) ?? const [];

    return PracticeItem(
      id: json['id'] as String? ?? '',
      surahName: json['surah_name'] as String? ?? '',
      surahNumber: json['surah_number'] as int? ?? 0,
      ayahLabel: json['ayah_label'] as String? ?? '',
      arabicName: json['arabic_name'] as String? ?? '',
      arabicText: json['arabic_text'] as String? ?? '',
      translation: json['translation'] as String? ?? '',
      focus: json['focus'] as String? ?? '',
      level: _displayLevel(json['level'] as String?),
      estimatedMinutes: json['estimated_minutes'] as int? ?? 5,
      referenceAudioUrl: json['reference_audio_url'] as String? ?? '',
      isDaily: json['is_daily'] as bool? ?? false,
      latinHint: json['latin_hint'] as String?,
      tags: tags.whereType<String>().toList(),
      ayahNumberStart: json['ayah_number_start'] as int?,
      ayahNumberEnd: json['ayah_number_end'] as int?,
      segments: const [],
    );
  }

  String _displayLevel(String? level) {
    if (level == null || level.isEmpty) return 'Beginner';
    return '${level[0].toUpperCase()}${level.substring(1)}';
  }
}
