import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sobat_ngaji/features/mushaf/data/services/page_session_service.dart';
import 'package:sobat_ngaji/features/mushaf/domain/entities/page_reading_state.dart';
import 'package:sobat_ngaji/features/mushaf/domain/entities/sequence_metrics.dart';

void main() {
  group('PageSessionService', () {
    test('createSession posts pageNumber and returns session ID', () async {
      final dio = Dio();
      dio.httpClientAdapter = _MockHttpAdapter((options) async {
        expect(options.path, '/page-sessions');
        expect(options.method, 'POST');
        final data = options.data as Map<String, dynamic>;
        expect(data['pageNumber'], 1);
        return ResponseBody.fromString(
          jsonEncode({'id': 'session-uuid-123', 'status': 'recording'}),
          201,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final service = PageSessionService(client: dio);
      final id = await service.createSession(pageNumber: 1);
      expect(id, 'session-uuid-123');
    });

    test('submitSummary posts metrics and failed words payload', () async {
      final dio = Dio();
      dio.httpClientAdapter = _MockHttpAdapter((options) async {
        expect(options.path, '/page-sessions/session-uuid-123/summary');
        expect(options.method, 'POST');
        final data = options.data as Map<String, dynamic>;
        expect(data['pageNumber'], 1);
        expect(data['elapsedSeconds'], 45);
        expect(data['compositeScore'], 88);
        expect(data['coveragePercent'], 100);
        expect((data['failedWords'] as List).length, 1);
        return ResponseBody.fromString(
          jsonEncode({'ok': true}),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final service = PageSessionService(client: dio);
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
            targetPhonemes: 'b - i - s - m',
            detectedPhonemes: 'b - i - s',
            similarity: 75.0,
            note: 'Kurang jelas di akhir kata',
          ),
        ],
      );

      expect(success, isTrue);
    });
  });
}

class _MockHttpAdapter implements HttpClientAdapter {
  _MockHttpAdapter(this._handler);

  final Future<ResponseBody> Function(RequestOptions options) _handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    return _handler(options);
  }

  @override
  void close({bool force = false}) {}
}
