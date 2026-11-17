import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sobat_ngaji/features/local_asr/data/local_phoneme_map.dart';
import 'package:sobat_ngaji/features/local_asr/domain/local_model_state.dart';
import 'package:sobat_ngaji/features/local_asr/presentation/local_model_controller.dart';
import 'package:sobat_ngaji/features/practice/domain/entities/practice_item.dart';
import 'package:sobat_ngaji/features/practice/presentation/controllers/practice_controller.dart';
import 'package:sobat_ngaji/features/practice/data/services/reference_audio_service.dart';
import 'package:sobat_ngaji/features/recording/data/repositories/recording_repository_impl.dart';
import 'package:sobat_ngaji/features/recording/domain/entities/recording_state.dart';
import 'package:sobat_ngaji/features/recording/domain/repositories/recording_repository.dart';
import 'package:sobat_ngaji/features/recording/presentation/controllers/recording_controller.dart';

void main() {
  test('concurrent prepare calls share one session creation', () async {
    final harness = _Harness();
    addTearDown(harness.dispose);

    await Future.wait([
      harness.controller.prepare('item_1'),
      harness.controller.prepare('item_1'),
    ]);

    expect(harness.repository.createSessionCalls, 1);
  });

  test('recording remains disabled until realtime session is ready', () async {
    final harness = _Harness();
    addTearDown(harness.dispose);

    await harness.controller.prepare('item_1');
    await harness.controller.start('item_1');
    expect(harness.state.status, RecordingStatus.idle);

    harness.repository.markReady();
    await Future<void>.delayed(Duration.zero);
    await harness.controller.start('item_1');
    expect(harness.state.status, RecordingStatus.recording);
  });

  test('records the selected local engine for an attempt', () async {
    final harness = _Harness(engine: RecordingEngine.local);
    addTearDown(harness.dispose);
    await harness.ready();

    await harness.controller.start('item_1');

    expect(harness.state.status, RecordingStatus.recording);
    expect(harness.state.engine, RecordingEngine.local);
  });

  test('local readiness starts immediately and applies partial alignment', () async {
    final harness = _Harness(
      engine: RecordingEngine.local,
      localReady: true,
      partialPrediction: 'بِسمِ',
    );
    addTearDown(harness.dispose);

    await harness.controller.prepare('item_1');
    await harness.controller.start('item_1');
    await Future<void>.delayed(Duration.zero);

    expect(harness.state.status, RecordingStatus.recording);
    expect(harness.state.engine, RecordingEngine.local);
    expect(harness.state.alignment.first.status, 'correct');
    expect(harness.state.alignment.last.status, 'pending');
  });

  test('permission denial exposes recovery after readiness', () async {
    final harness = _Harness(permissionGranted: false);
    addTearDown(harness.dispose);
    await harness.ready();

    await harness.controller.start('item_1');

    expect(harness.state.status, RecordingStatus.permissionRequired);
    await harness.controller.openPermissionSettings();
    expect(harness.repository.settingsOpened, isTrue);
  });

  test('primary streaming completion skips fallback upload', () async {
    final harness = _Harness();
    addTearDown(harness.dispose);
    await harness.ready();
    await harness.controller.start('item_1');
    await Future<void>.delayed(const Duration(milliseconds: 1050));

    await harness.controller.stop();
    harness.repository.complete('result_1');
    await Future<void>.delayed(Duration.zero);

    expect(harness.state.status, RecordingStatus.completed);
    expect(harness.state.resultId, 'result_1');
    expect(harness.repository.submitCalls, 0);
    expect(harness.repository.sentChunks, 1);
    expect(harness.state.attempts.single.resultId, 'result_1');
    expect(harness.repository.createSessionCalls, 2);
  });

  test('completed attempt prewarms a fresh session for hold retry', () async {
    final harness = _Harness();
    addTearDown(harness.dispose);
    await harness.ready();
    await harness.controller.start('item_1');
    await Future<void>.delayed(const Duration(milliseconds: 1050));
    await harness.controller.stop();

    harness.repository.complete('result_1');
    await Future<void>.delayed(Duration.zero);
    harness.repository.markReady();
    await Future<void>.delayed(Duration.zero);

    expect(harness.state.sessionId, 'session_2');
    expect(harness.state.status, RecordingStatus.completed);
    await harness.controller.start('item_1');
    expect(harness.state.status, RecordingStatus.recording);
    expect(harness.state.resultId, 'result_1');
    expect(harness.state.attempts.single.number, 1);
  });

  test('retry and optimistic cancel preserve the last completed result', () async {
    final harness = _Harness();
    addTearDown(harness.dispose);
    await harness.ready();
    await harness.controller.start('item_1');
    await Future<void>.delayed(const Duration(milliseconds: 1050));
    await harness.controller.stop();
    harness.repository.complete('result_1');
    await Future<void>.delayed(Duration.zero);
    harness.repository.markReady();
    await Future<void>.delayed(Duration.zero);

    await harness.controller.start('item_1');
    expect(harness.state.resultId, 'result_1');

    harness.controller.cancelAttempt();

    expect(harness.state.status, RecordingStatus.completed);
    expect(harness.state.resultId, 'result_1');
    expect(harness.state.attempts.single.resultId, 'result_1');
    expect(harness.state.readiness, RecordingReadiness.connecting);
  });

  test('switching ayah replaces the session even when old cancel is rejected', () async {
    final harness = _Harness(failCancelStreaming: true);
    addTearDown(harness.dispose);
    await harness.ready();

    await harness.controller.switchPractice('item_2');

    expect(harness.state.practiceId, 'item_2');
    expect(harness.state.sessionId, 'session_2');
    expect(harness.state.resultId, isNull);
    expect(harness.repository.createdPracticeIds, ['item_1', 'item_2']);
  });

  test('duplicate completion does not duplicate attempt or prewarm', () async {
    final harness = _Harness();
    addTearDown(harness.dispose);
    await harness.ready();
    await harness.controller.start('item_1');
    await Future<void>.delayed(const Duration(milliseconds: 1050));
    await harness.controller.stop();

    harness.repository.complete('result_1');
    await Future<void>.delayed(Duration.zero);
    harness.repository.complete('result_1');
    await Future<void>.delayed(Duration.zero);

    expect(harness.state.status, RecordingStatus.completed);
    expect(harness.state.attempts, hasLength(1));
    expect(harness.repository.createSessionCalls, 2);
  });

  test('fallback completion cannot regress completed state', () async {
    final harness = _Harness(completeDuringSubmit: true);
    addTearDown(harness.dispose);
    await harness.ready();
    await harness.controller.start('item_1');
    await Future<void>.delayed(const Duration(milliseconds: 1050));
    await harness.controller.stop();

    harness.repository.incomplete();
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(harness.state.status, RecordingStatus.completed);
    expect(harness.state.resultId, 'fallback_result');
    expect(harness.state.attempts, hasLength(1));
  });

  test('stream incomplete uploads local wav as fallback', () async {
    final harness = _Harness();
    addTearDown(harness.dispose);
    await harness.ready();
    await harness.controller.start('item_1');
    await Future<void>.delayed(const Duration(milliseconds: 1050));
    await harness.controller.stop();

    harness.repository.incomplete();
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(harness.repository.submitCalls, 1);
  });

  test('audio end transport failure uploads local wav as fallback', () async {
    final harness = _Harness(failFinishStreaming: true);
    addTearDown(harness.dispose);
    await harness.ready();
    await harness.controller.start('item_1');
    await Future<void>.delayed(const Duration(milliseconds: 1050));

    await harness.controller.stop();

    expect(harness.repository.submitCalls, 1);
    expect(harness.state.status, RecordingStatus.processing);
    expect(harness.state.resultId, 'fallback_result');
  });

  test('audio chunk transport failure uploads local wav as fallback', () async {
    final harness = _Harness(failAudioChunk: true);
    addTearDown(harness.dispose);
    await harness.ready();
    await harness.controller.start('item_1');
    await Future<void>.delayed(const Duration(milliseconds: 1050));

    await harness.controller.stop();

    expect(harness.repository.submitCalls, 1);
    expect(harness.state.status, RecordingStatus.processing);
    expect(harness.state.resultId, 'fallback_result');
  });
}

class _Harness {
  _Harness({
    bool permissionGranted = true,
    bool completeDuringSubmit = false,
    bool failFinishStreaming = false,
    bool failAudioChunk = false,
    bool failCancelStreaming = false,
    RecordingEngine engine = RecordingEngine.cloud,
    bool localReady = false,
    String? partialPrediction,
  }) {
    repository = _FakeRecordingRepository(
      permissionGranted: permissionGranted,
      completeDuringSubmit: completeDuringSubmit,
      failFinishStreaming: failFinishStreaming,
      failAudioChunk: failAudioChunk,
      failCancelStreaming: failCancelStreaming,
      engine: engine,
      partialPrediction: partialPrediction,
    );
    container = ProviderContainer(
      overrides: [
        recordingRepositoryProvider.overrideWithValue(repository),
        referenceAudioServiceProvider.overrideWithValue(
          MockReferenceAudioService(),
        ),
        practiceItemProvider.overrideWith((ref, id) async => _practiceItem),
        localPhonemeMapProvider.overrideWith(
          (ref) async => LocalPhonemeMap({
            _practiceItem.arabicText: 'بِسمِ للَااهِ',
          }),
        ),
        if (localReady)
          localModelControllerProvider.overrideWith(
            _ReadyLocalModelController.new,
          ),
      ],
    );
  }

  late final _FakeRecordingRepository repository;
  late final ProviderContainer container;

  RecordingController get controller => container.read(
    recordingControllerProvider.notifier,
  );
  RecordingState get state => container.read(recordingControllerProvider);

  Future<void> ready() async {
    await controller.prepare('item_1');
    repository.markReady();
    await Future<void>.delayed(Duration.zero);
  }

  void dispose() {
    container.dispose();
    repository.dispose();
  }
}

class _FakeRecordingRepository implements RecordingRepository {
  _FakeRecordingRepository({
    this.permissionGranted = true,
    this.completeDuringSubmit = false,
    this.failFinishStreaming = false,
    this.failAudioChunk = false,
    this.failCancelStreaming = false,
    this.engine = RecordingEngine.cloud,
    this.partialPrediction,
  });

  final bool permissionGranted;
  final bool completeDuringSubmit;
  final bool failFinishStreaming;
  final bool failAudioChunk;
  final bool failCancelStreaming;
  final RecordingEngine engine;
  final String? partialPrediction;
  final StreamController<RecordingEvent> _events = StreamController.broadcast();
  bool settingsOpened = false;
  int submitCalls = 0;
  int sentChunks = 0;
  int createSessionCalls = 0;
  final List<String> createdPracticeIds = [];

  void markReady() => _events.add(
    RecordingEvent(
      name: 'session.ready',
      description: 'ready',
      receivedAt: DateTime.now(),
      readiness: RecordingReadiness.ready,
    ),
  );

  void complete(String resultId) => _events.add(
    RecordingEvent(
      name: 'evaluation.completed',
      description: 'complete',
      receivedAt: DateTime.now(),
      resultId: resultId,
    ),
  );

  void incomplete() => _events.add(
    RecordingEvent(
      name: 'stream.incomplete',
      description: 'fallback',
      receivedAt: DateTime.now(),
      fallbackRequired: true,
    ),
  );

  @override
  Future<void> cancelRecorder() async {}

  @override
  Future<void> cancelStreaming(String sessionId) async {
    if (failCancelStreaming) throw StateError('session_invalid_state');
  }

  @override
  Future<RecordingSession> createSession(String practiceId) async {
    createSessionCalls++;
    createdPracticeIds.add(practiceId);
    return RecordingSession(
        id: 'session_$createSessionCalls',
        practiceId: practiceId,
        realtimeUrl: 'ws://localhost/session_$createSessionCalls',
        realtimeToken: '',
      );
  }

  @override
  Future<String?> finishStreaming(String sessionId) async {
    if (failFinishStreaming) throw StateError('socket closed');
    return null;
  }

  @override
  Future<void> notifyRecordingStopped(String sessionId) async {}

  @override
  Future<bool> openPermissionSettings() async => settingsOpened = true;

  @override
  Future<double> readAmplitude() async => 0.5;

  @override
  Future<bool> requestMicrophonePermission() async => permissionGranted;

  @override
  Future<String?> sendAudioChunk(
    String sessionId,
    int sequence,
    Uint8List chunk,
  ) async {
    if (failAudioChunk) throw StateError('chunk transport closed');
    sentChunks++;
    return partialPrediction;
  }

  @override
  Future<Stream<Uint8List>> startRecorder(String sessionId) async =>
      Stream.value(Uint8List(320));

  @override
  Future<RecordingEngine> startStreaming(String sessionId) async => engine;

  @override
  Future<String> stopRecorder(String sessionId) async => '/tmp/audio.wav';

  @override
  Future<String> submitRecording({
    required String sessionId,
    required String filePath,
    required int durationMs,
    void Function(double progress)? onProgress,
  }) async {
    submitCalls++;
    onProgress?.call(1);
    if (completeDuringSubmit) {
      complete('fallback_result');
      await Future<void>.delayed(Duration.zero);
    }
    return 'fallback_result';
  }

  @override
  Stream<RecordingEvent> watchSession(RecordingSession session) => _events.stream;

  void dispose() => _events.close();
}

class _ReadyLocalModelController extends LocalModelController {
  @override
  LocalModelState build() => const LocalModelState(
    phase: LocalModelPhase.ready,
    progress: 1,
    version: 'test',
  );
}

const _practiceItem = PracticeItem(
  id: 'item_1',
  surahName: 'Al-Fatihah',
  surahNumber: 1,
  ayahLabel: 'Ayat 1',
  arabicName: 'الفاتحة',
  arabicText: 'بِسْمِ اللّٰهِ',
  translation: 'Dengan nama Allah',
  focus: 'Uji bacaan',
  level: 'beginner',
  estimatedMinutes: 1,
  referenceAudioUrl: '',
  isDaily: true,
);
