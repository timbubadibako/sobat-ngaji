/// Academic & empirical metrics based on sequence alignment algorithm
/// (e.g. Needleman-Wunsch / Levenshtein / CTC forced alignment)
class SequenceMetrics {
  const SequenceMetrics({
    required this.cer,
    required this.per,
    required this.wer,
    required this.latencyMs,
    this.totalReferencePhonemes = 0,
    this.substitutedPhonemes = 0,
    this.deletedPhonemes = 0,
    this.insertedPhonemes = 0,
  });

  /// Character Error Rate (0.0 to 1.0)
  final double cer;

  /// Phoneme Error Rate (0.0 to 1.0)
  final double per;

  /// Word Error Rate (0.0 to 1.0)
  final double wer;

  /// Inference Latency in milliseconds
  final int latencyMs;

  final int totalReferencePhonemes;
  final int substitutedPhonemes;
  final int deletedPhonemes;
  final int insertedPhonemes;

  factory SequenceMetrics.empty() {
    return const SequenceMetrics(
      cer: 0.0,
      per: 0.0,
      wer: 0.0,
      latencyMs: 0,
    );
  }

  /// Calculates human-readable CER percentage string (e.g. "4.2%")
  String get cerPercent => '${(cer * 100).toStringAsFixed(1)}%';

  /// Calculates human-readable PER percentage string (e.g. "6.5%")
  String get perPercent => '${(per * 100).toStringAsFixed(1)}%';

  /// Calculates human-readable WER percentage string (e.g. "8.0%")
  String get werPercent => '${(wer * 100).toStringAsFixed(1)}%';

  /// Formatted latency string (e.g. "124 ms")
  String get latencyFormatted => '$latencyMs ms';

  Map<String, dynamic> toJson() => {
        'cer': cer,
        'per': per,
        'wer': wer,
        'latency_ms': latencyMs,
        'total_reference_phonemes': totalReferencePhonemes,
        'substituted_phonemes': substitutedPhonemes,
        'deleted_phonemes': deletedPhonemes,
        'inserted_phonemes': insertedPhonemes,
      };

  factory SequenceMetrics.fromJson(Map<String, dynamic> json) {
    return SequenceMetrics(
      cer: (json['cer'] as num?)?.toDouble() ?? 0.0,
      per: (json['per'] as num?)?.toDouble() ?? 0.0,
      wer: (json['wer'] as num?)?.toDouble() ?? 0.0,
      latencyMs: json['latency_ms'] as int? ?? 0,
      totalReferencePhonemes: json['total_reference_phonemes'] as int? ?? 0,
      substitutedPhonemes: json['substituted_phonemes'] as int? ?? 0,
      deletedPhonemes: json['deleted_phonemes'] as int? ?? 0,
      insertedPhonemes: json['inserted_phonemes'] as int? ?? 0,
    );
  }
}
