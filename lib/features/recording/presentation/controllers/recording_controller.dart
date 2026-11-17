import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../insight/presentation/controllers/insight_controller.dart';
import '../../../local_asr/data/local_evaluation_service.dart';
import '../../../local_asr/data/local_phoneme_map.dart';
import '../../../local_asr/presentation/local_model_controller.dart';
import '../../../practice/presentation/controllers/practice_controller.dart';
import '../../../practice/data/services/reference_audio_service.dart';
import '../../data/repositories/recording_repository_impl.dart';
import '../../domain/entities/recording_state.dart';
import '../../domain/repositories/recording_repository.dart';

class RecordingController extends Notifier<RecordingState> {
  static const minimumDuration = Duration(seconds: 1);
  static const maximumDuration = Duration(seconds: 30);
  static const completionDeadline = Duration(seconds: 5);

  StreamSubscription<RecordingEvent>? _eventSubscription;
  StreamSubscription<Uint8List>? _pcmSubscription;
  Timer? _ticker;
  Timer? _amplitudeTicker;
  Timer? _fallbackTimer;
  Timer? _completionTimer;
  Future<void> _sendChain = Future.value();
  Object? _streamingFailure;
  Future<void>? _prepareInFlight;
  String? _preparingPracticeId;
  int _sequence = 0;
  int _sessionGeneration = 0;
  DateTime? _lastSpectrumUpdate;
  bool _stopInProgress = false;
  bool _fallbackStarted = false;
  bool _recorderActive = false;
  final LocalEvaluationService _localEvaluation = LocalEvaluationService();
  String? _targetPhoneme;
  String? _arabicText;
  String _lastLocalPrediction = '';

  @override
  RecordingState build() {
    ref.onDispose(() {
      _eventSubscription?.cancel();
      _pcmSubscription?.cancel();
      _cancelTimers();
      unawaited(_deleteLocalAudio());
    });
    return const RecordingState.idle();
  }

  Future<void> prepare(String practiceId) async {
    if (state.practiceId == practiceId && state.sessionId != null) return;
    if (_preparingPracticeId == practiceId && _prepareInFlight != null) {
      return _prepareInFlight;
    }
    final generation = ++_sessionGeneration;
    final operation = _prepare(practiceId, generation: generation);
    _preparingPracticeId = practiceId;
    _prepareInFlight = operation;
    try {
      await operation;
    } finally {
      if (identical(_prepareInFlight, operation)) {
        _prepareInFlight = null;
        _preparingPracticeId = null;
      }
    }
  }

  Future<void> _prepare(
    String practiceId, {
    required int generation,
    bool initializeState = true,
  }) async {
    unawaited(_prepareLocalTarget(practiceId, generation));
    final preserveAttempt = state.practiceId == practiceId;
    final previousResultId = preserveAttempt ? state.resultId : null;
    final previousAttempts = preserveAttempt
        ? state.attempts
        : const <RecordingAttempt>[];
    if (initializeState) {
      state = RecordingState(
        status: previousResultId == null
            ? RecordingStatus.idle
            : RecordingStatus.completed,
        events: const [],
        practiceId: practiceId,
        resultId: previousResultId,
        attempts: previousAttempts,
        readiness: RecordingReadiness.connecting,
      );
    }
    try {
      final repository = ref.read(recordingRepositoryProvider);
      final session = await repository.createSession(practiceId);
      if (generation != _sessionGeneration || state.practiceId != practiceId) {
        unawaited(_cancelSessionQuietly(repository, session.id));
        return;
      }
      await _eventSubscription?.cancel();
      if (generation != _sessionGeneration || state.practiceId != practiceId) {
        unawaited(_cancelSessionQuietly(repository, session.id));
        return;
      }
      _eventSubscription = repository.watchSession(session).listen((event) {
        if (generation == _sessionGeneration) _handleEvent(event);
      }, onError: (error, stack) {
        if (generation == _sessionGeneration) _handleRealtimeError(error, stack);
      });
      if (generation == _sessionGeneration && state.practiceId == practiceId) {
        state = state.copyWith(sessionId: session.id);
      }
    } on Object catch (error) {
      if (generation != _sessionGeneration || state.practiceId != practiceId) return;
      _fail(error, 'AI belum dapat dihubungkan. Coba lagi.');
      state = state.copyWith(readiness: RecordingReadiness.offline);
    }
  }

  Future<void> switchPractice(String practiceId) async {
    if (state.practiceId == practiceId) return;
    final repository = ref.read(recordingRepositoryProvider);
    final oldSessionId = state.sessionId;
    final oldAudioPath = state.audioFilePath;
    final oldPcmSubscription = _pcmSubscription;
    final oldEventSubscription = _eventSubscription;
    final recorderWasActive = _recorderActive;
    final generation = ++_sessionGeneration;

    _cancelTimers();
    _pcmSubscription = null;
    _eventSubscription = null;
    _recorderActive = false;
    _stopInProgress = false;
    _fallbackStarted = false;
    state = RecordingState(
      status: RecordingStatus.idle,
      events: const [],
      practiceId: practiceId,
      readiness: RecordingReadiness.connecting,
    );

    await oldPcmSubscription?.cancel();
    if (recorderWasActive) {
      try {
        await repository.cancelRecorder();
      } on Object {
        // The old recorder may already have stopped after evaluation.
      }
    }
    if (oldSessionId != null) {
      await _cancelSessionQuietly(repository, oldSessionId);
    }
    await oldEventSubscription?.cancel();
    if (oldAudioPath != null) await _deletePath(oldAudioPath);
    if (generation != _sessionGeneration || state.practiceId != practiceId) return;
    await _prepare(
      practiceId,
      generation: generation,
      initializeState: false,
    );
  }

  Future<void> _cancelSessionQuietly(
    RecordingRepository repository,
    String sessionId,
  ) async {
    try {
      await repository.cancelStreaming(sessionId);
    } on Object {
      // Completed or already-cancelled sessions need no further cleanup.
    }
  }

  Future<bool> preflightMicrophone() async {
    try {
      final granted = await ref
          .read(recordingRepositoryProvider)
          .requestMicrophonePermission();
      if (!granted) {
        state = state.copyWith(
          status: RecordingStatus.permissionRequired,
          message: 'Izin mikrofon diperlukan sebelum mulai merekam.',
        );
      }
      return granted;
    } on Object {
      return false;
    }
  }

  Future<void> start(String practiceId) async {
    final localReady = ref.read(localModelControllerProvider).isReady;
    if (state.practiceId != practiceId ||
        (!localReady && state.readiness != RecordingReadiness.ready) ||
        state.status == RecordingStatus.recording) {
      return;
    }
    final sessionId = state.sessionId;
    if (sessionId == null) return;
    try {
      final repository = ref.read(recordingRepositoryProvider);
      await ref.read(referenceAudioServiceProvider).stop();
      final granted = await repository.requestMicrophonePermission();
      if (!granted) {
        state = state.copyWith(
          status: RecordingStatus.permissionRequired,
          message: 'Izin mikrofon belum aktif. Aktifkan untuk mulai merekam.',
        );
        return;
      }
      final engine = await repository.startStreaming(sessionId);
      if (engine == RecordingEngine.local &&
          (_targetPhoneme == null || _arabicText == null)) {
        await _prepareLocalTarget(practiceId, _sessionGeneration);
      }
      final pcm = await repository.startRecorder(sessionId);
      _sequence = 0;
      _sendChain = Future.value();
      _streamingFailure = null;
      _lastLocalPrediction = '';
      _pcmSubscription = pcm.listen(
        (chunk) {
          final sequence = _sequence++;
          _updateSpectrum(chunk);
          _sendChain = _sendChain
              .then((_) => repository.sendAudioChunk(sessionId, sequence, chunk))
              .then((prediction) {
                if (engine == RecordingEngine.local && prediction != null) {
                  _applyLocalPrediction(prediction);
                }
              })
              .catchError((Object error) {
                _streamingFailure ??= error;
              });
        },
        onError: _handlePcmError,
      );
      _recorderActive = true;
      _fallbackStarted = false;
      state = state.copyWith(
        status: RecordingStatus.recording,
        startedAt: DateTime.now(),
        elapsed: Duration.zero,
        message: null,
        alignmentRevision: 0,
        alignment: const [],
        spectrum: const [],
        engine: engine,
      );
      _restartTickers();
      unawaited(_haptic(HapticFeedback.mediumImpact));
    } on Object catch (error) {
      _fail(error, 'Rekaman belum berhasil dimulai. Coba lagi.');
    }
  }

  Future<void> _prepareLocalTarget(String practiceId, int generation) async {
    try {
      final item = await ref.read(practiceItemProvider(practiceId).future);
      final phonemeMap = await ref.read(localPhonemeMapProvider.future);
      if (generation != _sessionGeneration || state.practiceId != practiceId) {
        return;
      }
      _arabicText = item.arabicText;
      _targetPhoneme = phonemeMap.targetFor(item.arabicText);
    } on Object {
      // Cloud alignment remains available when a local target is unavailable.
    }
  }

  void _applyLocalPrediction(String prediction, {bool finalResult = false}) {
    final target = _targetPhoneme;
    final arabic = _arabicText;
    final normalized = prediction.replaceAll(RegExp(r'\s+'), '');
    if (target == null || arabic == null || normalized.isEmpty ||
        (!finalResult && normalized == _lastLocalPrediction) ||
        (state.status != RecordingStatus.recording && !finalResult)) {
      return;
    }
    _lastLocalPrediction = normalized;
    final segments = _localEvaluation
        .alignPartial(
          targetPhoneme: target,
          arabicText: arabic,
          prediction: prediction,
          finalResult: finalResult,
        )
        .map(
          (segment) => AlignmentSegment(
            start: segment['start'] as int,
            end: segment['end'] as int,
            status: segment['status'] as String,
          ),
        )
        .toList();
    state = state.copyWith(
      alignmentRevision: state.alignmentRevision + 1,
      alignment: segments,
    );
  }

  void _updateSpectrum(Uint8List chunk) {
    final now = DateTime.now();
    if (_lastSpectrumUpdate != null &&
        now.difference(_lastSpectrumUpdate!) <
            const Duration(milliseconds: 80)) {
      return;
    }
    _lastSpectrumUpdate = now;
    const binCount = 8;
    final sampleCount = chunk.length ~/ 2;
    if (sampleCount < binCount) return;
    final samplesPerBin = sampleCount ~/ binCount;
    final levels = List<double>.filled(binCount, 0);
    for (var bin = 0; bin < binCount; bin++) {
      var sumSquares = 0.0;
      final start = bin * samplesPerBin;
      final end = bin == binCount - 1
          ? sampleCount
          : (bin + 1) * samplesPerBin;
      for (var sample = start; sample < end; sample++) {
        final byteIndex = sample * 2;
        var value = chunk[byteIndex] | (chunk[byteIndex + 1] << 8);
        if (value >= 0x8000) value -= 0x10000;
        final normalized = value / 32768.0;
        sumSquares += normalized * normalized;
      }
      final rms = math.sqrt(sumSquares / (end - start));
      levels[bin] = (rms * 4.5).clamp(0.08, 1.0);
    }
    if (state.status == RecordingStatus.recording) {
      state = state.copyWith(spectrum: levels);
    }
  }

  Future<void> stop() async {
    if (_stopInProgress || state.status != RecordingStatus.recording) return;
    final sessionId = state.sessionId;
    if (sessionId == null) return;
    _stopInProgress = true;
    _ticker?.cancel();
    _amplitudeTicker?.cancel();
    final wallDuration = state.startedAt == null
        ? state.elapsed
        : DateTime.now().difference(state.startedAt!);
    final duration = state.elapsed > wallDuration ? state.elapsed : wallDuration;
    try {
      final repository = ref.read(recordingRepositoryProvider);
      final filePath = await repository.stopRecorder(sessionId);
      _recorderActive = false;
      unawaited(_pcmSubscription?.cancel());
      _pcmSubscription = null;
      if (duration < minimumDuration) {
        await repository.cancelStreaming(sessionId);
        state = state.copyWith(
          status: RecordingStatus.failed,
          elapsed: duration,
          audioFilePath: filePath,
          message: 'Rekaman terlalu singkat. Rekam minimal 1 detik.',
        );
        return;
      }
      state = state.copyWith(
        status: RecordingStatus.processing,
        elapsed: duration,
        audioFilePath: filePath,
        message: 'Menyelesaikan evaluasi awal...',
      );
      try {
        await _sendChain;
        if (_streamingFailure case final failure?) throw failure;
        final finalPred = await repository.finishStreaming(sessionId);
        if (finalPred != null && finalPred.isNotEmpty) {
          _applyLocalPrediction(finalPred, finalResult: true);
        }
      } on Object {
        await _runFallback();
        return;
      }
      _fallbackTimer?.cancel();
      _fallbackTimer = Timer(const Duration(seconds: 2), () {
        if (state.status == RecordingStatus.processing) {
          unawaited(_runFallback());
        }
      });
      _completionTimer?.cancel();
      _completionTimer = Timer(completionDeadline, () {
        if (state.status == RecordingStatus.processing ||
            state.status == RecordingStatus.uploading) {
          _fail(
            TimeoutException('evaluation deadline'),
            'Evaluasi melewati batas 5 detik. Coba rekam ulang.',
          );
        }
      });
      unawaited(_haptic(HapticFeedback.mediumImpact));
    } on Object catch (error) {
      _fail(error, 'Audio belum berhasil diproses. Coba rekam ulang.');
    } finally {
      _stopInProgress = false;
    }
  }

  Future<void> _runFallback() async {
    if (_fallbackStarted || state.status == RecordingStatus.completed) return;
    final sessionId = state.sessionId;
    final filePath = state.audioFilePath;
    if (sessionId == null || filePath == null) {
      _fail(
        TimeoutException('stream finalization timeout'),
        'Evaluasi melewati batas waktu. Coba rekam ulang.',
      );
      return;
    }
    _fallbackStarted = true;
    try {
      final resultId = await ref
          .read(recordingRepositoryProvider)
          .submitRecording(
            sessionId: sessionId,
            filePath: filePath,
            durationMs: state.elapsed.inMilliseconds,
            onProgress: (progress) {
              if (state.status != RecordingStatus.completed) {
                state = state.copyWith(
                  status: RecordingStatus.uploading,
                  uploadProgress: progress.clamp(0, 1),
                );
              }
            },
          );
      if (state.status == RecordingStatus.completed) return;
      state = state.copyWith(
        status: RecordingStatus.processing,
        resultId: resultId,
        clearAudioFilePath: true,
      );
    } on Object catch (error) {
      _fail(error, 'Audio belum berhasil dikirim. Coba rekam ulang.');
    }
  }

  Future<void> retrySubmission() => _runFallback();

  Future<void> pauseForInterruption() async {
    if (state.status == RecordingStatus.recording) await cancel();
  }

  Future<void> cancel() async {
    _sessionGeneration++;
    _cancelTimers();
    final repository = ref.read(recordingRepositoryProvider);
    final sessionId = state.sessionId;
    if (_recorderActive) await repository.cancelRecorder();
    if (sessionId != null) await _cancelSessionQuietly(repository, sessionId);
    await _pcmSubscription?.cancel();
    _recorderActive = false;
    await _deleteLocalAudio();
    state = const RecordingState.idle();
    unawaited(_haptic(HapticFeedback.selectionClick));
  }

  void cancelAttempt() {
    if (state.status != RecordingStatus.recording) return;
    _cancelTimers();
    final repository = ref.read(recordingRepositoryProvider);
    final practiceId = state.practiceId;
    final sessionId = state.sessionId;
    final localPath = state.audioFilePath;
    final pcmSubscription = _pcmSubscription;
    final eventSubscription = _eventSubscription;
    final recorderWasActive = _recorderActive;
    final generation = ++_sessionGeneration;
    _pcmSubscription = null;
    _eventSubscription = null;
    _recorderActive = false;
    _stopInProgress = false;
    _fallbackStarted = false;

    state = RecordingState(
      status: state.resultId == null
          ? RecordingStatus.idle
          : RecordingStatus.completed,
      events: state.events,
      practiceId: practiceId,
      resultId: state.resultId,
      attempts: state.attempts,
      readiness: RecordingReadiness.connecting,
    );
    unawaited(_haptic(HapticFeedback.selectionClick));
    unawaited(() async {
      try {
        await pcmSubscription?.cancel();
        if (recorderWasActive) await repository.cancelRecorder();
        if (sessionId != null) await repository.cancelStreaming(sessionId);
        await eventSubscription?.cancel();
        if (localPath != null) await _deletePath(localPath);
      } on Object {
        // Optimistic cancel remains authoritative even if cleanup is partial.
      }
      if (generation == _sessionGeneration && practiceId != null) {
        await prepare(practiceId);
      }
    }());
  }

  void _restartTickers() {
    final repository = ref.read(recordingRepositoryProvider);
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (state.status != RecordingStatus.recording) return;
      final elapsed = state.elapsed + const Duration(seconds: 1);
      state = state.copyWith(elapsed: elapsed);
      if (elapsed >= maximumDuration) unawaited(stop());
    });
    _amplitudeTicker = Timer.periodic(const Duration(milliseconds: 160), (_) async {
      if (state.status != RecordingStatus.recording) return;
      try {
        final amplitude = await repository.readAmplitude();
        if (state.status == RecordingStatus.recording) {
          state = state.copyWith(amplitude: amplitude);
        }
      } on Object {
        // Missing amplitude samples do not invalidate audio capture.
      }
    });
  }

  Future<void> openPermissionSettings() {
    return ref.read(recordingRepositoryProvider).openPermissionSettings();
  }

  void _handleEvent(RecordingEvent event) {
    final events = [...state.events, event];
    if (event.readiness != null) {
      state = state.copyWith(readiness: event.readiness, events: events);
      return;
    }
    if (event.name == 'alignment.partial' &&
        event.revision != null &&
        event.revision! > state.alignmentRevision) {
      state = state.copyWith(
        events: events,
        alignmentRevision: event.revision,
        alignment: event.alignment,
      );
      return;
    }
    if (event.name == 'stream.incomplete' || event.fallbackRequired) {
      state = state.copyWith(events: events);
      unawaited(_runFallback());
      return;
    }
    if (event.name == 'evaluation.completed') {
      _fallbackTimer?.cancel();
      _completionTimer?.cancel();
      final localPath = state.audioFilePath;
      final resultId = event.resultId;
      if (resultId != null &&
          resultId.isNotEmpty &&
          state.status == RecordingStatus.completed &&
          state.resultId == resultId) {
        state = state.copyWith(events: events);
        return;
      }
      final attempts = resultId == null || resultId.isEmpty
          ? state.attempts
          : [
              ...state.attempts,
              RecordingAttempt(
                number: state.attempts.length + 1,
                resultId: resultId,
              ),
            ];
      state = state.copyWith(
        status: RecordingStatus.completed,
        events: events,
        resultId: resultId,
        attempts: attempts,
        clearAudioFilePath: true,
      );
      ref.invalidate(insightControllerProvider);
      if (localPath != null) unawaited(_deletePath(localPath));
      final practiceId = state.practiceId;
      if (practiceId != null) unawaited(_prepareNextSession(practiceId));
      return;
    }
    if (event.name == 'evaluation.failed') {
      _completionTimer?.cancel();
      state = state.copyWith(
        status: RecordingStatus.failed,
        events: events,
        message: event.description,
      );
      return;
    }
    state = state.copyWith(events: events);
  }

  Future<void> _prepareNextSession(String practiceId) async {
    final generation = ++_sessionGeneration;
    state = state.copyWith(readiness: RecordingReadiness.connecting);
    try {
      final repository = ref.read(recordingRepositoryProvider);
      final session = await repository.createSession(practiceId);
      if (generation != _sessionGeneration || state.practiceId != practiceId) {
        unawaited(_cancelSessionQuietly(repository, session.id));
        return;
      }
      await _eventSubscription?.cancel();
      if (generation != _sessionGeneration || state.practiceId != practiceId) {
        unawaited(_cancelSessionQuietly(repository, session.id));
        return;
      }
      _eventSubscription = repository.watchSession(session).listen((event) {
        if (generation == _sessionGeneration) _handleEvent(event);
      }, onError: (error, stack) {
        if (generation == _sessionGeneration) _handleRealtimeError(error, stack);
      });
      state = state.copyWith(sessionId: session.id);
    } on Object {
      state = state.copyWith(readiness: RecordingReadiness.offline);
    }
  }

  void _handleRealtimeError(Object error, StackTrace stackTrace) {
    state = state.copyWith(readiness: RecordingReadiness.offline);
    if (state.status == RecordingStatus.processing) unawaited(_runFallback());
  }

  void _handlePcmError(Object error, StackTrace stackTrace) {
    _fail(error, 'Aliran mikrofon terputus. Coba rekam ulang.');
  }

  void _fail(Object error, String fallback) {
    final message = error is AppFailure ? error.message : fallback;
    state = state.copyWith(status: RecordingStatus.failed, message: message);
  }

  Future<void> _deleteLocalAudio() async {
    final path = state.audioFilePath;
    if (path == null || path.startsWith('mock://')) return;
    final file = File(path);
    if (await file.exists()) await file.delete();
  }

  void _cancelTimers() {
    _ticker?.cancel();
    _amplitudeTicker?.cancel();
    _fallbackTimer?.cancel();
    _completionTimer?.cancel();
  }

  Future<void> _deletePath(String path) async {
    if (path.startsWith('mock://')) return;
    final file = File(path);
    if (await file.exists()) await file.delete();
  }

  Future<void> _haptic(Future<void> Function() feedback) async {
    try {
      await feedback();
    } on Object {
      // Haptic support varies by platform.
    }
  }

  Future<void> reset() async {
    final practiceId = state.practiceId;
    await cancel();
    if (practiceId != null) await prepare(practiceId);
  }
}

final recordingControllerProvider =
    NotifierProvider<RecordingController, RecordingState>(
      RecordingController.new,
    );
