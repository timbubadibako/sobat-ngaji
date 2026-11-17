import 'dart:typed_data';

import '../entities/recording_state.dart';

/// Boundary for recorder, session, upload, and realtime events.
abstract interface class RecordingRepository {
  Future<bool> requestMicrophonePermission();

  Future<bool> openPermissionSettings();

  Future<RecordingSession> createSession(String practiceId);

  Future<Stream<Uint8List>> startRecorder(String sessionId);

  Future<void> cancelRecorder();

  Future<double> readAmplitude();

  Future<String> stopRecorder(String sessionId);

  Future<String> submitRecording({
    required String sessionId,
    required String filePath,
    required int durationMs,
    void Function(double progress)? onProgress,
  });

  Stream<RecordingEvent> watchSession(RecordingSession session);

  Future<void> notifyRecordingStopped(String sessionId);

  Future<RecordingEngine> startStreaming(String sessionId);

  Future<String?> sendAudioChunk(
    String sessionId,
    int sequence,
    Uint8List chunk,
  );

  Future<String?> finishStreaming(String sessionId);

  Future<void> cancelStreaming(String sessionId);
}
