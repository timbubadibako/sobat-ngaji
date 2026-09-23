import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../../../../core/network/api_client.dart';
import '../../domain/entities/recording_state.dart';

abstract interface class RealtimeRecordingService {
  Stream<RecordingEvent> connect(RecordingSession session);

  Future<void> send(String sessionId, String eventName);

  Future<void> sendPayload(
    String sessionId,
    String eventName,
    Map<String, dynamic> payload,
  );

  Future<void> sendChunk(String sessionId, int sequence, Uint8List chunk);
}

class BackendRealtimeRecordingService implements RealtimeRecordingService {
  final Map<String, WebSocketChannel> _channels = {};
  final Map<String, Completer<void>> _audioStarted = {};

  @override
  Stream<RecordingEvent> connect(RecordingSession session) async* {
    Object? lastError;
    for (var attempt = 0; attempt < 3; attempt++) {
      final uri = _realtimeUri(session);
      final channel = WebSocketChannel.connect(uri);
      _channels[session.id] = channel;

      try {
        await channel.ready.timeout(const Duration(seconds: 8));
        await for (final payload in channel.stream) {
          final event = parseRecordingEvent(payload);
          if (event != null) {
            if (event.name == 'audio.started') {
              _audioStarted.remove(session.id)?.complete();
            }
            yield event;
          }
        }
        return;
      } on Object catch (error) {
        lastError = error;
        if (attempt == 2) rethrow;
        final delay = Duration(milliseconds: 500 * (1 << attempt));
        yield RecordingEvent(
          name: 'realtime.reconnecting',
          description: 'Koneksi realtime terputus. Menyambungkan ulang...',
          receivedAt: DateTime.now(),
        );
        await Future<void>.delayed(delay);
      } finally {
        _channels.remove(session.id);
        await channel.sink.close();
      }
    }
    if (lastError != null) throw lastError;
  }

  @override
  Future<void> send(String sessionId, String eventName) async {
    final channel = _channels[sessionId];
    if (channel == null) {
      if (eventName == 'audio.start') {
        throw StateError('Koneksi realtime belum siap.');
      }
      return;
    }
    final started = eventName == 'audio.start'
        ? (_audioStarted[sessionId] = Completer<void>())
        : null;
    channel.sink.add(jsonEncode({'type': eventName, 'sessionId': sessionId}));
    if (started != null) {
      try {
        await started.future.timeout(const Duration(seconds: 8));
      } finally {
        _audioStarted.remove(sessionId);
      }
    }
  }

  @override
  Future<void> sendPayload(
    String sessionId,
    String eventName,
    Map<String, dynamic> payload,
  ) async {
    final channel = _channels[sessionId];
    if (channel == null) throw StateError('Koneksi realtime belum siap.');
    channel.sink.add(
      jsonEncode({
        'type': eventName,
        'sessionId': sessionId,
        'payload': payload,
      }),
    );
  }

  @override
  Future<void> sendChunk(
    String sessionId,
    int sequence,
    Uint8List chunk,
  ) async {
    final channel = _channels[sessionId];
    if (channel == null) throw StateError('Koneksi realtime belum siap.');
    final frame = ByteData(4 + chunk.length);
    frame.setUint32(0, sequence, Endian.big);
    frame.buffer.asUint8List().setRange(4, 4 + chunk.length, chunk);
    channel.sink.add(frame.buffer.asUint8List());
  }

  Uri _realtimeUri(RecordingSession session) {
    final apiUri = Uri.parse(apiBaseUrl);
    final fallback = apiUri.replace(
      scheme: apiUri.scheme == 'https' ? 'wss' : 'ws',
      path: '/v1/realtime/practice-sessions/${session.id}',
      query: '',
    );
    var uri = session.realtimeUrl.isEmpty
        ? fallback
        : Uri.parse(session.realtimeUrl);
    if (_isLoopback(uri.host) && !_isLoopback(apiUri.host)) {
      uri = uri.replace(
        scheme: apiUri.scheme == 'https' ? 'wss' : 'ws',
        host: apiUri.host,
        port: apiUri.hasPort ? apiUri.port : null,
      );
    }
    if (session.realtimeToken.isEmpty) return uri;
    return uri.replace(
      queryParameters: {...uri.queryParameters, 'token': session.realtimeToken},
    );
  }

  bool _isLoopback(String host) =>
      host == '127.0.0.1' || host == 'localhost' || host == '::1';

  Future<void> dispose() async {
    final channels = _channels.values.toList();
    _channels.clear();
    for (final completer in _audioStarted.values) {
      if (!completer.isCompleted) {
        completer.completeError(StateError('Koneksi realtime ditutup.'));
      }
    }
    _audioStarted.clear();
    for (final channel in channels) {
      await channel.sink.close();
    }
  }
}

class MockRealtimeRecordingService implements RealtimeRecordingService {
  const MockRealtimeRecordingService();

  @override
  Stream<RecordingEvent> connect(RecordingSession session) async* {
    yield RecordingEvent(
      name: 'recording.started',
      description: 'Client event accepted',
      receivedAt: DateTime.now(),
    );
  }

  @override
  Future<void> send(String sessionId, String eventName) async {}

  @override
  Future<void> sendPayload(
    String sessionId,
    String eventName,
    Map<String, dynamic> payload,
  ) async {}

  @override
  Future<void> sendChunk(String sessionId, int sequence, Uint8List chunk) async {}
}

final realtimeRecordingServiceProvider = Provider<RealtimeRecordingService>((
  ref,
) {
  final service = BackendRealtimeRecordingService();
  ref.onDispose(service.dispose);
  return service;
});

RecordingEvent? parseRecordingEvent(Object? payload) {
  try {
    final json = jsonDecode(payload.toString()) as Map<String, dynamic>;
    final type = json['type'] as String?;
    if (type == null || type.isEmpty) return null;
    final nested = json['payload'];
    final data = nested is Map<String, dynamic> ? nested : json;
    final segments = (data['segments'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(
          (item) => AlignmentSegment(
            start: item['start'] as int? ?? 0,
            end: item['end'] as int? ?? 0,
            status: item['status'] as String? ?? 'pending',
          ),
        )
        .toList(growable: false);
    return RecordingEvent(
      name: type,
      description: data['message'] as String? ?? _eventDescription(type),
      receivedAt: DateTime.now(),
      resultId: data['resultId'] as String?,
      readiness: _parseReadiness(data['status'] as String?),
      revision: data['revision'] as int?,
      alignment: segments,
      fallbackRequired: data['fallbackRequired'] as bool? ?? false,
    );
  } on Object {
    return null;
  }
}

RecordingReadiness? _parseReadiness(String? value) => switch (value) {
  'connecting' => RecordingReadiness.connecting,
  'warming_up' || 'not_ready' => RecordingReadiness.warmingUp,
  'ready' || 'started' || 'recording' => RecordingReadiness.ready,
  'busy' => RecordingReadiness.busy,
  'offline' => RecordingReadiness.offline,
  _ => null,
};

String _eventDescription(String type) => switch (type) {
  'audio.chunk.received' => 'Potongan audio diterima.',
  'audio.uploaded' => 'Audio berhasil dikirim.',
  'evaluation.queued' => 'Evaluasi masuk antrean.',
  'evaluation.processing' => 'AI sedang memproses bacaan.',
  'evaluation.completed' => 'Evaluasi awal selesai.',
  'evaluation.failed' => 'Evaluasi awal belum berhasil.',
  _ => type,
};
