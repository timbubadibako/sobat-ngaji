import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/page_reading_state.dart';
import '../../domain/entities/sequence_metrics.dart';

final pageSessionServiceProvider = Provider<PageSessionService>((ref) {
  return PageSessionService();
});

/// Supabase-backed recitation session persistence.
/// Stores page sessions directly in PostgreSQL `page_sessions` & `page_failed_words`.
class PageSessionService {
  PageSessionService({SupabaseClient? client})
      : _client = client;

  final SupabaseClient? _client;

  SupabaseClient get _effectiveClient => _client ?? Supabase.instance.client;

  Future<String?> createSession({
    required int pageNumber,
    String? clientSessionId,
  }) async {
    try {
      final user = _effectiveClient.auth.currentUser;
      if (user == null) return null;

      final row = await _effectiveClient.from('page_sessions').insert({
        'user_id': user.id,
        'page_number': pageNumber,
        'status': 'started',
        'client_session_id': clientSessionId,
        'device_platform': Platform.isAndroid
            ? 'android'
            : Platform.isIOS
                ? 'ios'
                : 'desktop',
        'app_version': '1.0.0',
      }).select('id').single();

      return row['id'] as String?;
    } catch (_) {
      // Offline fallback: don't block user
      return null;
    }
  }

  Future<bool> submitSummary({
    required String sessionId,
    required int pageNumber,
    required int elapsedSeconds,
    required int compositeScore,
    required int coveragePercent,
    required SequenceMetrics metrics,
    required List<WordEvaluationDetail> failedWords,
  }) async {
    try {
      final user = _effectiveClient.auth.currentUser;
      if (user == null) return false;

      // 1. Update session status & summary
      await _effectiveClient.from('page_sessions').update({
        'status': 'completed',
        'elapsed_seconds': elapsedSeconds,
        'composite_score': compositeScore,
        'coverage_percent': coveragePercent,
        'cer': metrics.cer,
        'per': metrics.per,
        'wer': metrics.wer,
        'latency_ms': metrics.latencyMs,
        'total_reference_phonemes': metrics.totalReferencePhonemes,
        'substituted_phonemes': metrics.substitutedPhonemes,
        'deleted_phonemes': metrics.deletedPhonemes,
        'inserted_phonemes': metrics.insertedPhonemes,
        'completed_at': DateTime.now().toIso8601String(),
      }).eq('id', sessionId);

      // 2. Insert failed words if any
      if (failedWords.isNotEmpty) {
        final rows = failedWords.map((fw) {
          final weakLetter = _extractWeakLetter(fw.arabicText);
          return {
            'page_session_id': sessionId,
            'location': fw.location,
            'text_uthmani': fw.arabicText,
            'status': fw.status.name,
            'target_phonemes': fw.targetPhonemes,
            'detected_phonemes': fw.detectedPhonemes,
            'weak_letter': weakLetter,
            'similarity': fw.similarity,
            'note': fw.note,
          };
        }).toList();

        await _effectiveClient.from('page_failed_words').insert(rows);
      }

      return true;
    } catch (_) {
      return false;
    }
  }

  /// Records single verse recitation score directly upon verse transition
  Future<bool> commitVerseRecitation({
    required int pageNumber,
    required String verseKey,
    required int verseNumber,
    required int score,
    required int wordsPassed,
    required int totalWords,
    required List<WordEvaluationDetail> failedWords,
  }) async {
    try {
      final user = _effectiveClient.auth.currentUser;
      if (user == null) return false;

      // Upsert verse record to page_verse_recitations or log audit
      await _effectiveClient.from('verse_recitations').insert({
        'user_id': user.id,
        'page_number': pageNumber,
        'verse_key': verseKey,
        'verse_number': verseNumber,
        'score': score,
        'words_passed': wordsPassed,
        'total_words': totalWords,
        'failed_count': failedWords.length,
        'created_at': DateTime.now().toIso8601String(),
      });
      return true;
    } catch (_) {
      // Offline fallback: don't block recitation loop
      return false;
    }
  }

  String? _extractWeakLetter(String arabicText) {
    final clean = arabicText.replaceAll(
      RegExp(r'[\u064B-\u065F\u0670\u06D6-\u06ED]'),
      '',
    );
    return clean.isNotEmpty ? clean[0] : null;
  }
}
