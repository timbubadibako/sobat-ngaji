import 'package:flutter_test/flutter_test.dart';
import 'package:sobat_ngaji/features/mushaf/data/services/page_session_service.dart';
import 'package:sobat_ngaji/features/mushaf/domain/entities/page_reading_state.dart';
import 'package:sobat_ngaji/features/mushaf/domain/entities/sequence_metrics.dart';

void main() {
  group('PageSessionService', () {
    test('createSession safely returns null in offline/unauthenticated test mode', () async {
      final service = PageSessionService();
      final id = await service.createSession(pageNumber: 1);
      // Without authenticated Supabase instance in test, returns null gracefully
      expect(id, isNull);
    });

    test('submitSummary safely returns false when offline/unauthenticated', () async {
      final service = PageSessionService();
      final success = await service.submitSummary(
        sessionId: 'session-uuid-123',
        pageNumber: 1,
        elapsedSeconds: 45,
        compositeScore: 88,
        coveragePercent: 100,
        metrics: const SequenceMetrics(
          cer: 0.05,
          per: 0.08,
          wer: 0.10,
          latencyMs: 120,
          totalReferencePhonemes: 70,
          substitutedPhonemes: 2,
          deletedPhonemes: 1,
          insertedPhonemes: 0,
        ),
        failedWords: const [
          WordEvaluationDetail(
            location: '1:1:1',
            arabicText: 'بِسْمِ',
            status: WordFeedbackStatus.tajweedWarn,
            targetPhonemes: 'b i s m i',
            detectedPhonemes: 'b i s m',
            similarity: 0.85,
            note: 'Kurang panjang',
          ),
        ],
      );

      expect(success, isFalse);
    });
  });
}
