import 'sequence_metrics.dart';

enum PageReadingStatus {
  idle,
  preparing,
  active,
  evaluating,
  completed,
}

enum WordFeedbackStatus {
  pending,
  passed,
  tajweedWarn,
  makhrajError,
  unrecited,
}

/// Detailed phoneme & talaqqi diagnosis for an individual recited word.
class WordEvaluationDetail {
  const WordEvaluationDetail({
    required this.location,
    required this.arabicText,
    required this.status,
    required this.targetPhonemes,
    required this.detectedPhonemes,
    required this.similarity,
    required this.note,
  });

  final String location;
  final String arabicText;
  final WordFeedbackStatus status;
  final String targetPhonemes;
  final String detectedPhonemes;
  final double similarity;
  final String note;
}

/// State for the non-intrusive full-page continuous Quran recitation mode.
class PageReadingState {
  const PageReadingState({
    this.status = PageReadingStatus.idle,
    this.currentWordLocation,
    this.elapsed = Duration.zero,
    this.wordEvaluations = const {},
    this.wordDetails = const {},
    this.fluencyScore = 0.0,
    this.wordsPassed = 0,
    this.totalWords = 0,
    this.isMinimalFeedback = true,
    this.metrics,
    this.audioCachePath,
    this.spectrum = const [0.12, 0.18, 0.14, 0.22, 0.16, 0.12],
    this.inputVolume = 0.0,
    this.liveTargetPhoneme = '',
    this.liveDetectedPhoneme = '',
    this.lastLatencyMs = 0,
    this.lastDpCost = 0.0,
    this.tempoCategory = 'Tadwir',
    this.phonemesPerSecond = 0.0,
    this.baselineD1Sec = 0.0,
    this.thresholdMadSec = 0.0,
    this.relativeMadRatio = 0.0,
    this.madDurationPassed = true,
    this.ramUsageMb = 0.0,
    this.emptyAudioWarning,
  });

  final PageReadingStatus status;
  final String? currentWordLocation;
  final Duration elapsed;
  final Map<String, WordFeedbackStatus> wordEvaluations;
  final Map<String, WordEvaluationDetail> wordDetails;
  final double fluencyScore;
  final int wordsPassed;
  final int totalWords;
  final bool isMinimalFeedback;
  final SequenceMetrics? metrics;
  final String? audioCachePath;

  /// Dynamic multi-bin audio spectrum levels (0.0 to 1.0) for live waveform
  final List<double> spectrum;

  /// Peak volume amplitude level (0.0 to 1.0)
  final double inputVolume;

  /// Live telemetry fields for exhibition / research debug panel
  final String liveTargetPhoneme;
  final String liveDetectedPhoneme;
  final int lastLatencyMs;
  final double lastDpCost;
  final String tempoCategory;
  final double phonemesPerSecond;

  /// [SUP 3.4.1] Durasi rata-rata 1 harakat dasar pembaca (d1) dalam detik dari timestamp CTC.
  final double baselineD1Sec;

  /// [SUP 3.4.1] Ambang batas durasi mad/ghunnah (T_mad = 1.7 * d1) dalam detik.
  final double thresholdMadSec;

  /// Rasio durasi aktual mad/ghunnah terhadap 1 harakat pembaca (d_mad / d1).
  final double relativeMadRatio;

  /// True jika seluruh segmen mad/ghunnah yang terdeteksi memenuhi ambang >= T_mad.
  final bool madDurationPassed;

  /// [SUP 3.6.3] Konsumsi memori kerja riil (MB) dari OS (`ProcessInfo.currentRss`).
  final double ramUsageMb;

  /// [SUP Tabel 3.7 BB-03] Peringatan eksplisit ketika rekaman berakhir tanpa suara terdeteksi.
  final String? emptyAudioWarning;

  bool get isPreparing => status == PageReadingStatus.preparing;
  bool get isActive => status == PageReadingStatus.active;
  bool get isEvaluating => status == PageReadingStatus.evaluating;
  bool get isCompleted => status == PageReadingStatus.completed;

  /// Page coverage percentage: (recited words / total words in page) * 100
  double get pageCoverage {
    if (totalWords == 0) return 0.0;
    final recited = wordEvaluations.values
        .where((st) => st != WordFeedbackStatus.pending && st != WordFeedbackStatus.unrecited)
        .length;
    return ((recited / totalWords) * 100).clamp(0.0, 100.0);
  }

  /// Composite recitation score (0 - 100) taking coverage, accuracy, and tajweed into account
  int get compositeScore {
    if (totalWords == 0) return 0;
    final passed = wordEvaluations.values.where((st) => st == WordFeedbackStatus.passed).length;
    final warns = wordEvaluations.values.where((st) => st == WordFeedbackStatus.tajweedWarn).length;
    final errors = wordEvaluations.values.where((st) => st == WordFeedbackStatus.makhrajError).length;

    final evaluatedCount = passed + warns + errors;
    if (evaluatedCount == 0) return 0;

    // Quality factor of the recited portions
    final quality = (passed * 1.0 + warns * 0.65 + errors * 0.2) / evaluatedCount;
    // Coverage factor (weight 30% coverage + 70% accuracy)
    final coverageFactor = (evaluatedCount / totalWords).clamp(0.0, 1.0);
    final finalScore = (quality * 70.0) + (coverageFactor * 30.0);
    return finalScore.round().clamp(0, 100);
  }

  PageReadingState copyWith({
    PageReadingStatus? status,
    String? currentWordLocation,
    Duration? elapsed,
    Map<String, WordFeedbackStatus>? wordEvaluations,
    Map<String, WordEvaluationDetail>? wordDetails,
    double? fluencyScore,
    int? wordsPassed,
    int? totalWords,
    bool? isMinimalFeedback,
    SequenceMetrics? metrics,
    String? audioCachePath,
    List<double>? spectrum,
    double? inputVolume,
    String? liveTargetPhoneme,
    String? liveDetectedPhoneme,
    int? lastLatencyMs,
    double? lastDpCost,
    String? tempoCategory,
    double? phonemesPerSecond,
    double? baselineD1Sec,
    double? thresholdMadSec,
    double? relativeMadRatio,
    bool? madDurationPassed,
    double? ramUsageMb,
    String? emptyAudioWarning,
    bool clearEmptyAudioWarning = false,
    bool clearCurrentWord = false,
  }) {
    return PageReadingState(
      status: status ?? this.status,
      currentWordLocation: clearCurrentWord ? null : (currentWordLocation ?? this.currentWordLocation),
      elapsed: elapsed ?? this.elapsed,
      wordEvaluations: wordEvaluations ?? this.wordEvaluations,
      wordDetails: wordDetails ?? this.wordDetails,
      fluencyScore: fluencyScore ?? this.fluencyScore,
      wordsPassed: wordsPassed ?? this.wordsPassed,
      totalWords: totalWords ?? this.totalWords,
      isMinimalFeedback: isMinimalFeedback ?? this.isMinimalFeedback,
      metrics: metrics ?? this.metrics,
      audioCachePath: audioCachePath ?? this.audioCachePath,
      spectrum: spectrum ?? this.spectrum,
      inputVolume: inputVolume ?? this.inputVolume,
      liveTargetPhoneme: liveTargetPhoneme ?? this.liveTargetPhoneme,
      liveDetectedPhoneme: liveDetectedPhoneme ?? this.liveDetectedPhoneme,
      lastLatencyMs: lastLatencyMs ?? this.lastLatencyMs,
      lastDpCost: lastDpCost ?? this.lastDpCost,
      tempoCategory: tempoCategory ?? this.tempoCategory,
      phonemesPerSecond: phonemesPerSecond ?? this.phonemesPerSecond,
      baselineD1Sec: baselineD1Sec ?? this.baselineD1Sec,
      thresholdMadSec: thresholdMadSec ?? this.thresholdMadSec,
      relativeMadRatio: relativeMadRatio ?? this.relativeMadRatio,
      madDurationPassed: madDurationPassed ?? this.madDurationPassed,
      ramUsageMb: ramUsageMb ?? this.ramUsageMb,
      emptyAudioWarning: clearEmptyAudioWarning
          ? null
          : (emptyAudioWarning ?? this.emptyAudioWarning),
    );
  }
}
