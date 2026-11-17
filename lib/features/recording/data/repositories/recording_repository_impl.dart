import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_client.dart';
import '../../domain/entities/recording_state.dart';
import '../../domain/repositories/recording_repository.dart';
import '../services/audio_recorder_service.dart';
import '../services/audio_upload_service.dart';
import '../services/realtime_recording_service.dart';
import '../../../evaluation/data/services/evaluation_request_service.dart';
import '../../../local_asr/data/zipformer_local_service.dart';
import '../../../local_asr/domain/local_model_state.dart';
import '../../../local_asr/presentation/local_model_controller.dart';

/// Coordinates recorder lifecycle and realtime session events.
class RecordingRepositoryImpl implements RecordingRepository {
  RecordingRepositoryImpl({
    required this.audioRecorderService,
    required this.realtimeRecordingService,
    required this.client,
    required this.audioUploadService,
    required this.evaluationRequestService,
    required this.localModelState,
    required this.localService,
  });

  final AudioRecorderService audioRecorderService;
  final RealtimeRecordingService realtimeRecordingService;
  final Dio client;
  final AudioUploadService audioUploadService;
  final EvaluationRequestService evaluationRequestService;
  final LocalModelState localModelState;
  final ZipformerLocalService localService;
  final Set<String> _localSessions = {};

  @override
  Future<bool> requestMicrophonePermission() {
    return audioRecorderService.requestPermission();
  }

  @override
  Future<bool> openPermissionSettings() {
    return audioRecorderService.openSettings();
  }

  @override
  Future<RecordingSession> createSession(String practiceId) async {
    try {
      final response = await client.post<Map<String, dynamic>>(
        '/practice-sessions',
        data: {
          'practiceItemId': practiceId,
          'clientSessionId':
              'client_${practiceId}_${DateTime.now().millisecondsSinceEpoch}',
          'device': {
            'platform': defaultTargetPlatform.name,
            'model': 'flutter',
            'appVersion': '0.1.0',
          },
        },
      );
      final session = response.data?['session'] as Map<String, dynamic>? ?? {};
      final realtime =
          response.data?['realtime'] as Map<String, dynamic>? ?? const {};
      final sessionId = session['id'] as String?;
      if (sessionId == null || sessionId.isEmpty) {
        throw const FormatException('Session id tidak tersedia.');
      }
      return RecordingSession(
        id: sessionId,
        practiceId: practiceId,
        realtimeUrl: realtime['url'] as String? ?? '',
        realtimeToken: realtime['token'] as String? ?? '',
      );
    } on Object catch (error) {
      throw mapDioFailure(
        error,
        fallbackCode: 'session_create_failed',
        fallbackMessage: 'Sesi latihan belum berhasil dibuat.',
      );
    }
  }

  @override
  Future<Stream<Uint8List>> startRecorder(String sessionId) {
    return audioRecorderService.start(sessionId);
  }

  @override
  Future<void> cancelRecorder() => audioRecorderService.cancel();

  @override
  Future<double> readAmplitude() => audioRecorderService.amplitude();

  @override
  Future<String> stopRecorder(String sessionId) {
    return audioRecorderService.stop(sessionId);
  }

  @override
  Future<String> submitRecording({
    required String sessionId,
    required String filePath,
    required int durationMs,
    void Function(double progress)? onProgress,
  }) async {
    final audio = await audioUploadService.uploadSimple(
      sessionId: sessionId,
      filePath: filePath,
      mimeType: 'audio/wav',
      durationMs: durationMs,
      sampleRate: 16000,
      channels: 1,
      codec: 'pcm_s16le',
      onProgress: onProgress,
    );
    final evaluation = await evaluationRequestService.requestEvaluation(
      sessionId: sessionId,
      audioId: audio.id,
    );
    final file = File(filePath);
    if (await file.exists()) await file.delete();
    return evaluation.resultId;
  }

  @override
  Stream<RecordingEvent> watchSession(RecordingSession session) {
    return realtimeRecordingService.connect(session);
  }

  @override
  Future<void> notifyRecordingStopped(String sessionId) {
    return realtimeRecordingService.send(sessionId, 'recording.stopped');
  }

  @override
  Future<RecordingEngine> startStreaming(String sessionId) async {
    if (localModelState.isReady && localService.isLoaded) {
      try {
        await localService.startAttempt();
        _localSessions.add(sessionId);
        return RecordingEngine.local;
      } on Object {
        _localSessions.remove(sessionId);
      }
    }
    await realtimeRecordingService.send(sessionId, 'audio.start');
    return RecordingEngine.cloud;
  }

  @override
  Future<String?> sendAudioChunk(
    String sessionId,
    int sequence,
    Uint8List chunk,
  ) async {
    if (_localSessions.contains(sessionId)) {
      return await localService.acceptPcm16(chunk);
    }
    await realtimeRecordingService.sendChunk(sessionId, sequence, chunk);
    return null;
  }

  @override
  Future<String?> finishStreaming(String sessionId) async {
    if (_localSessions.remove(sessionId)) {
      final prediction = await localService.finishAttempt();
      await realtimeRecordingService.sendPayload(
        sessionId,
        'local.prediction.final',
        {'prediction': prediction},
      );
      return prediction;
    }
    await realtimeRecordingService.send(sessionId, 'audio.end');
    return null;
  }

  @override
  Future<void> cancelStreaming(String sessionId) async {
    if (_localSessions.remove(sessionId)) await localService.cancelAttempt();
    await realtimeRecordingService.send(sessionId, 'session.cancel');
  }
}

final recordingRepositoryProvider = Provider<RecordingRepository>((ref) {
  return RecordingRepositoryImpl(
    audioRecorderService: ref.watch(audioRecorderServiceProvider),
    realtimeRecordingService: ref.watch(realtimeRecordingServiceProvider),
    client: ref.watch(apiClientProvider),
    audioUploadService: ref.watch(audioUploadServiceProvider),
    evaluationRequestService: ref.watch(evaluationRequestServiceProvider),
    localModelState: ref.watch(localModelControllerProvider),
    localService: ref.watch(zipformerLocalServiceProvider),
  );
});
