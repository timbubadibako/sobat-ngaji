import 'dart:math' as math;

/// Speaker-relative tempo normalization (Hadr / Tadwir / Tahqiq) computing
/// per-speaker 1-harakat baseline (d1) and adaptive duration thresholds
/// T_mad = alphaMad * d1 and T_ghunnah = alphaGhunnah * d1 from Sherpa-ONNX CTC timestamps.
abstract final class TempoNormalizer {
  static const _harakat = {'َ', 'ِ', 'ُ'};

  static Map<String, dynamic> evaluateFromCtcTimestamps({
    required List<String> tokens,
    required List<double> timestamps,
    double alphaMad = 1.7,
    double alphaGhunnah = 1.7,
  }) {
    if (tokens.isEmpty || timestamps.length < 2) {
      return {
        'tempo_category': 'Tadwir',
        'phonemes_per_second': 0.0,
        'baseline_d1_sec': 0.0,
        'threshold_mad_sec': 0.0,
        'threshold_ghunnah_sec': 0.0,
        'relative_mad_ratio': 2.0,
        'mad_passed': true,
        'ghunnah_passed': true,
        'shortened_mad_count': 0,
        'shortened_ghunnah_count': 0,
      };
    }

    final count = math.min(tokens.length, timestamps.length);
    final shortDurations = <double>[];
    final madDurations = <double>[];
    final ghunnahDurations = <double>[];

    for (var i = 0; i < count - 1; i++) {
      final token = tokens[i];
      final dur = (timestamps[i + 1] - timestamps[i]).clamp(0.01, 2.5);
      final isMadToken = token.length >= 2 &&
          (token.contains('اا') ||
              token.contains('وو') ||
              token.contains('يي') ||
              token.contains('ۦ') ||
              token.contains('ۥ'));
      final isGhunnahToken = token.contains('ممم') ||
          token.contains('ننن') ||
          token.contains('ں') ||
          token.contains('۾');
      final isShortVowel = !isMadToken &&
          !isGhunnahToken &&
          (_harakat.any(token.contains) || token.length <= 2);

      if (isMadToken) {
        madDurations.add(dur);
      } else if (isGhunnahToken) {
        ghunnahDurations.add(dur);
      } else if (isShortVowel) {
        shortDurations.add(dur);
      }
    }

    final totalSpanSec = (timestamps[count - 1] - timestamps.first).clamp(0.1, 600.0);
    final phonemesPerSec = count / totalSpanSec;
    final tempoCategory = classifyTempo(phonemesPerSec);

    final d1 = shortDurations.isEmpty
        ? (totalSpanSec / count)
        : shortDurations.reduce((a, b) => a + b) / shortDurations.length;
    final tMad = alphaMad * d1;
    final tGhunnah = alphaGhunnah * d1;

    final shortenedMad = madDurations.where((d) => d < tMad).length;
    final shortenedGhunnah = ghunnahDurations.where((d) => d < tGhunnah).length;
    final avgMad = madDurations.isEmpty
        ? (d1 * 2.0)
        : madDurations.reduce((a, b) => a + b) / madDurations.length;
    final relativeMadRatio = d1 > 0 ? (avgMad / d1) : 2.0;

    return {
      'tempo_category': tempoCategory,
      'phonemes_per_second': _round(phonemesPerSec, 2),
      'baseline_d1_sec': _round(d1, 4),
      'threshold_mad_sec': _round(tMad, 4),
      'threshold_ghunnah_sec': _round(tGhunnah, 4),
      'relative_mad_ratio': _round(relativeMadRatio, 2),
      'mad_passed': shortenedMad == 0,
      'ghunnah_passed': shortenedGhunnah == 0,
      'shortened_mad_count': shortenedMad,
      'shortened_ghunnah_count': shortenedGhunnah,
    };
  }

  static Map<String, dynamic> evaluateFromRate({
    required int phonemeCount,
    required int elapsedMs,
    List<int>? shortVowelDurationsMs,
    List<int>? madVowelDurationsMs,
  }) {
    final safeSeconds = (elapsedMs <= 0 ? 1 : elapsedMs) / 1000.0;
    final phonemesPerSecond = phonemeCount <= 0 ? 0.0 : phonemeCount / safeSeconds;

    double relativeMadRatio = 2.0;
    if (shortVowelDurationsMs != null &&
        shortVowelDurationsMs.isNotEmpty &&
        madVowelDurationsMs != null &&
        madVowelDurationsMs.isNotEmpty) {
      final avgShort = shortVowelDurationsMs.reduce((a, b) => a + b) /
          shortVowelDurationsMs.length;
      final avgMad = madVowelDurationsMs.reduce((a, b) => a + b) /
          madVowelDurationsMs.length;
      if (avgShort > 0) {
        relativeMadRatio = avgMad / avgShort;
      }
    }

    return {
      'tempo_category': classifyTempo(phonemesPerSecond),
      'phonemes_per_second': _round(phonemesPerSecond, 2),
      'relative_mad_ratio': _round(relativeMadRatio, 2),
      'mad_passed': relativeMadRatio >= 1.7,
    };
  }

  static String classifyTempo(double phonemesPerSecond) {
    if (phonemesPerSecond >= 13.0) return 'Hadr';
    if (phonemesPerSecond >= 7.5) return 'Tadwir';
    return 'Tahqiq';
  }

  static double _round(double value, int places) =>
      double.parse(value.toStringAsFixed(places));
}
