import 'package:flutter_test/flutter_test.dart';
import 'package:sobat_ngaji/features/recording/data/services/realtime_recording_service.dart';
import 'package:sobat_ngaji/features/recording/domain/entities/recording_state.dart';

void main() {
  test('parses completed event with result id', () {
    final event = parseRecordingEvent(
      '{"type":"evaluation.completed","payload":{"resultId":"result_1"}}',
    );

    expect(event?.name, 'evaluation.completed');
    expect(event?.resultId, 'result_1');
    expect(event?.description, 'Evaluasi awal selesai.');
  });

  test('parses readiness and alignment payload', () {
    final ready = parseRecordingEvent(
      '{"type":"session.ready","payload":{"status":"started"}}',
    );
    final alignment = parseRecordingEvent(
      '{"type":"alignment.partial","payload":{"revision":2,'
      '"segments":[{"start":0,"end":3,"status":"correct"}]}}',
    );

    expect(ready?.readiness, RecordingReadiness.ready);
    expect(alignment?.revision, 2);
    expect(alignment?.alignment.single.status, 'correct');
  });

  test('ignores malformed realtime payload', () {
    expect(parseRecordingEvent('not-json'), isNull);
    expect(parseRecordingEvent('{"message":"missing type"}'), isNull);
  });
}
