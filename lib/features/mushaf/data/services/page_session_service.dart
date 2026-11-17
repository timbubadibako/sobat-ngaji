import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_client.dart';
import '../../domain/entities/page_reading_state.dart';
import '../../domain/entities/sequence_metrics.dart';

final pageSessionServiceProvider = Provider<PageSessionService>((ref) {
  return PageSessionService(client: ref.watch(apiClientProvider));
});

class PageSessionService {
  PageSessionService({required Dio client}) : _client = client;

  final Dio _client;

  Future<String?> createSession({
    required int pageNumber,
    String? clientSessionId,
  }) async {
    try {
      final response = await _client.post(
        '/page-sessions',
        data: {
          'pageNumber': pageNumber,
          if (clientSessionId != null) 'clientSessionId': clientSessionId,
          'device': {
            'platform': Platform.isAndroid ? 'android' : Platform.isIOS ? 'ios' : 'desktop',
            'appVersion': '1.0.0',
          },
        },
      );
      if (response.statusCode == 201 && response.data is Map<String, dynamic>) {
        return (response.data as Map<String, dynamic>)['id'] as String?;
      }
    } catch (_) {
      // Offline fallback: don't block user
    }
    return null;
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
      final payload = {
        'pageNumber': pageNumber,
        'elapsedSeconds': elapsedSeconds,
        'compositeScore': compositeScore,
        'coveragePercent': coveragePercent,
        'metrics': {
          'cer': metrics.cer,
          'per': metrics.per,
          'wer': metrics.wer,
          'latencyMs': metrics.latencyMs,
          'totalReferencePhonemes': metrics.totalReferencePhonemes,
          'substitutedPhonemes': metrics.substitutedPhonemes,
          'deletedPhonemes': metrics.deletedPhonemes,
          'insertedPhonemes': metrics.insertedPhonemes,
        },
        'failedWords': failedWords.map((fw) {
          final weakLetter = _extractWeakLetter(fw.arabicText);
          return {
            'location': fw.location,
            'textUthmani': fw.arabicText,
            'status': fw.status.name,
            'targetPhonemes': fw.targetPhonemes,
            'detectedPhonemes': fw.detectedPhonemes,
            'weakLetter': weakLetter,
            'similarity': fw.similarity,
            'note': fw.note,
          };
        }).toList(),
      };

      final response = await _client.post(
        '/page-sessions/$sessionId/summary',
        data: payload,
      );
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  String? _extractWeakLetter(String arabicText) {
    final clean = arabicText.replaceAll(RegExp(r'[\u064B-\u065F\u0670\u06D6-\u06ED]'), '');
    return clean.isNotEmpty ? clean[0] : null;
  }
}
