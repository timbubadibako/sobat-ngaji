/// Explicit recording lifecycle state.
class RecordingState {
  const RecordingState({
    required this.status,
    required this.events,
    this.sessionId,
    this.practiceId,
    this.startedAt,
    this.message,
    this.resultId,
    this.uploadProgress = 0,
    this.elapsed = Duration.zero,
    this.amplitude = 0,
    this.spectrum = const [],
    this.audioFilePath,
    this.readiness = RecordingReadiness.connecting,
    this.alignmentRevision = 0,
    this.alignment = const [],
    this.attempts = const [],
    this.engine = RecordingEngine.cloud,
  });

  const RecordingState.idle()
    : status = RecordingStatus.idle,
      events = const [],
      sessionId = null,
      practiceId = null,
      startedAt = null,
      message = null,
      resultId = null,
      uploadProgress = 0,
      elapsed = Duration.zero,
      amplitude = 0,
      spectrum = const [],
      audioFilePath = null,
      readiness = RecordingReadiness.connecting,
      alignmentRevision = 0,
      alignment = const [],
      attempts = const [],
      engine = RecordingEngine.cloud;

  final RecordingStatus status;
  final List<RecordingEvent> events;
  final String? sessionId;
  final String? practiceId;
  final DateTime? startedAt;
  final String? message;
  final String? resultId;
  final double uploadProgress;
  final Duration elapsed;
  final double amplitude;
  final List<double> spectrum;
  final String? audioFilePath;
  final RecordingReadiness readiness;
  final int alignmentRevision;
  final List<AlignmentSegment> alignment;
  final List<RecordingAttempt> attempts;
  final RecordingEngine engine;

  Duration get duration {
    return elapsed;
  }

  RecordingState copyWith({
    RecordingStatus? status,
    List<RecordingEvent>? events,
    String? sessionId,
    String? practiceId,
    DateTime? startedAt,
    String? message,
    String? resultId,
    double? uploadProgress,
    Duration? elapsed,
    double? amplitude,
    List<double>? spectrum,
    String? audioFilePath,
    bool clearAudioFilePath = false,
    RecordingReadiness? readiness,
    int? alignmentRevision,
    List<AlignmentSegment>? alignment,
    List<RecordingAttempt>? attempts,
    bool clearResultId = false,
    RecordingEngine? engine,
  }) {
    return RecordingState(
      status: status ?? this.status,
      events: events ?? this.events,
      sessionId: sessionId ?? this.sessionId,
      practiceId: practiceId ?? this.practiceId,
      startedAt: startedAt ?? this.startedAt,
      message: message ?? this.message,
      resultId: clearResultId ? null : resultId ?? this.resultId,
      uploadProgress: uploadProgress ?? this.uploadProgress,
      elapsed: elapsed ?? this.elapsed,
      amplitude: amplitude ?? this.amplitude,
      spectrum: spectrum ?? this.spectrum,
      audioFilePath: clearAudioFilePath
          ? null
          : audioFilePath ?? this.audioFilePath,
      readiness: readiness ?? this.readiness,
      alignmentRevision: alignmentRevision ?? this.alignmentRevision,
      alignment: alignment ?? this.alignment,
      attempts: attempts ?? this.attempts,
      engine: engine ?? this.engine,
    );
  }
}

class RecordingAttempt {
  const RecordingAttempt({required this.number, required this.resultId});

  final int number;
  final String resultId;
}

enum RecordingReadiness { connecting, warmingUp, ready, busy, offline }

enum RecordingEngine { cloud, local }

class AlignmentSegment {
  const AlignmentSegment({
    required this.start,
    required this.end,
    required this.status,
  });

  final int start;
  final int end;
  final String status;
}

enum RecordingStatus {
  idle,
  permissionRequired,
  recording,
  paused,
  uploading,
  processing,
  completed,
  failed,
}

/// Realtime event surfaced by the recording WebSocket adapter.
class RecordingEvent {
  const RecordingEvent({
    required this.name,
    required this.description,
    required this.receivedAt,
    this.resultId,
    this.readiness,
    this.revision,
    this.alignment = const [],
    this.fallbackRequired = false,
  });

  final String name;
  final String description;
  final DateTime receivedAt;
  final String? resultId;
  final RecordingReadiness? readiness;
  final int? revision;
  final List<AlignmentSegment> alignment;
  final bool fallbackRequired;
}

class RecordingSession {
  const RecordingSession({
    required this.id,
    required this.practiceId,
    required this.realtimeUrl,
    required this.realtimeToken,
  });

  final String id;
  final String practiceId;
  final String realtimeUrl;
  final String realtimeToken;
}
