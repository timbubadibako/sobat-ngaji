import '../domain/algorithms/levenshtein_aligner.dart';
import '../domain/algorithms/post_ctc_token_normalizer.dart';
import '../domain/algorithms/tempo_normalizer.dart';
import '../domain/algorithms/weighted_levenshtein_aligner.dart';
import '../domain/entities/weighted_levenshtein_config.dart';

class LocalEvaluationService {
  static const _diacritics = {'َ', 'ِ', 'ُ', 'ْ', 'ّ', 'ٰ', 'ٓ', '۟'};
  static const _arabicLetters = <String>{
    'ا', 'ب', 'ت', 'ث', 'ج', 'ح', 'خ', 'د', 'ذ', 'ر', 'ز', 'س', 'ش', 'ص',
    'ض', 'ط', 'ظ', 'ع', 'غ', 'ف', 'ق', 'ك', 'ل', 'م', 'ن', 'ه', 'و', 'ي',
    'ء', 'ں',
  };
  static const _harakat = {'َ': 'fathah', 'ِ': 'kasrah', 'ُ': 'dhammah'};
  static const _longVowels = {'ا', 'ي', 'و', 'ۦ', 'ۥ'};
  static const _ghunnah = {'ن', 'م', 'ں'};

  Map<String, dynamic> evaluate(
    String targetPhoneme,
    String prediction, {
    RecitationLevel level = RecitationLevel.intermediate,
    bool includeWeighted = false,
  }) {
    final targetClean = _normalize(targetPhoneme);
    var predictionClean = _normalize(prediction);
    final selected = _selectRepeatAware(targetClean, predictionClean);
    predictionClean = selected.prediction;
    final corrections = [...selected.corrections];
    final targetWords = targetPhoneme
        .split(RegExp(r'\s+'))
        .map(_normalize)
        .where((word) => word.isNotEmpty)
        .toList();
    final detectedWords = _splitPredictionByWords(targetWords, predictionClean);
    final correctedPrediction = detectedWords.join();
    if (correctedPrediction.isNotEmpty &&
        correctedPrediction != predictionClean &&
        _align(targetClean, correctedPrediction).distance <
            _align(targetClean, predictionClean).distance) {
      for (final part in _skippedParts(predictionClean, detectedWords)) {
        corrections.add({
          'type': 'inline_superseded',
          'detected': part,
          'selected': correctedPrediction,
          'note':
              'Bagian pengulangan awal diabaikan karena bacaan setelahnya lebih cocok dengan target.',
        });
      }
      predictionClean = correctedPrediction;
    }
    final alignment = _align(targetClean, predictionClean);
    final cer = targetClean.isEmpty ? 0.0 : alignment.distance / targetClean.length;
    final similarity = ((1 - cer).clamp(0.0, 1.0) * 100);
    final differences = _compact(alignment.operations);
    final result = <String, dynamic>{
      'target_clean': targetClean,
      'prediction_clean': predictionClean,
      'self_corrections': corrections,
      'edit_count': alignment.distance,
      'cer': _round(cer, 6),
      'similarity': _round(similarity, 2),
      'exact_match': targetClean == predictionClean,
      'differences': differences,
      'tajwid_feedback': differences.map(_interpret).toList(),
    };
    if (includeWeighted) {
      final weightedAlignment = _weightedAlign(
        targetClean,
        predictionClean,
        WeightedLevenshteinConfig.fromLevel(level),
      );
      result['weighted_distance'] = _round(weightedAlignment.weightedDistance, 2);
      result['weighted_similarity'] = _round(weightedAlignment.weightedSimilarity, 2);
    }
    return result;
  }

  /// [SUP 3.4.2 / Tabel 3.3 & 3.4] Evaluasi murni Weighted Levenshtein Distance
  /// dengan konfigurasi bobot fonetis bertingkat dan predikat pedagogis (Mumtaz / Jayyid / Dha'if).
  Map<String, dynamic> evaluateWeighted(
    String targetPhoneme,
    String prediction, {
    RecitationLevel level = RecitationLevel.intermediate,
  }) {
    final targetClean = _normalize(targetPhoneme);
    final predictionClean = _normalize(prediction);
    final config = WeightedLevenshteinConfig.fromLevel(level);
    final alignment = _weightedAlign(targetClean, predictionClean, config);
    final grade = TajweedGrade.fromSimilarity(alignment.weightedSimilarity);
    return {
      'target_clean': targetClean,
      'prediction_clean': predictionClean,
      'level': level.name,
      'weighted_distance': _round(alignment.weightedDistance, 3),
      'similarity': _round(alignment.weightedSimilarity, 2),
      'grade': grade.label,
      'exact_match': targetClean == predictionClean,
      'passed': alignment.weightedSimilarity >= config.passedThreshold,
      'status': alignment.weightedSimilarity >= config.passedThreshold
          ? 'passed'
          : alignment.weightedSimilarity >= config.tajweedWarnThreshold
              ? 'tajweedWarn'
              : 'makhrajError',
      'operations': alignment.operations,
    };
  }

  Map<String, dynamic> evaluateTempoFromCtcTimestamps({
    required List<String> tokens,
    required List<double> timestamps,
    double alphaMad = 1.7,
    double alphaGhunnah = 1.7,
  }) =>
      TempoNormalizer.evaluateFromCtcTimestamps(
        tokens: tokens,
        timestamps: timestamps,
        alphaMad: alphaMad,
        alphaGhunnah: alphaGhunnah,
      );

  Map<String, dynamic> evaluateTempoNormalization({
    required int phonemeCount,
    required int elapsedMs,
    List<int>? shortVowelDurationsMs,
    List<int>? madVowelDurationsMs,
  }) =>
      TempoNormalizer.evaluateFromRate(
        phonemeCount: phonemeCount,
        elapsedMs: elapsedMs,
        shortVowelDurationsMs: shortVowelDurationsMs,
        madVowelDurationsMs: madVowelDurationsMs,
      );

  List<Map<String, dynamic>> alignPartial({
    required String targetPhoneme,
    required String arabicText,
    required String prediction,
    bool finalResult = false,
    RecitationLevel level = RecitationLevel.intermediate,
    bool enableRepeatAware = false,
  }) {
    final config = WeightedLevenshteinConfig.fromLevel(level);
    final targetWords = targetPhoneme
        .split(RegExp(r'\s+'))
        .map(_normalize)
        .where((word) => word.isNotEmpty)
        .toList();
    final arabicWords = RegExp(r'\S+')
        .allMatches(arabicText)
        .map((match) => (match.start, match.end))
        .toList();
    final selected = enableRepeatAware
        ? _selectRepeatAware(
            _normalize(targetPhoneme),
            _normalize(prediction),
          ).prediction
        : _normalize(prediction);
    final detectedWords = _splitPredictionByWords(targetWords, selected);
    final segments = <Map<String, dynamic>>[];
    var exactPrefix = '';

    for (var index = 0; index < arabicWords.length; index++) {
      final range = arabicWords[index];
      var status = 'pending';
      var wordSim = 0.0;
      var weightedCost = 0.0;

      if (index < targetWords.length && index < detectedWords.length) {
        final previousPrefixLength = exactPrefix.length;
        exactPrefix += targetWords[index];
        final detected = detectedWords[index];
        final targetWord = targetWords[index];

        var weightedEval = evaluateWeighted(targetWord, detected, level: level);
        wordSim = (weightedEval['similarity'] as num?)?.toDouble() ?? 0.0;
        weightedCost = (weightedEval['weighted_distance'] as num?)?.toDouble() ?? 0.0;

        // Dynamic Hamzah Wasal & Iltiqa' Sakinain Tolerant Match:
        // 1) Initial hamzah wasal (ءِ, ءَ, ءُ) or weak breathy 'ه' after hamzah wasal (e.g. اِهْدِنَا)
        // 2) Trailing mad drop when connected to next word's alif-lam (e.g. اِهْدِنَا الصِّرَاطَ -> نَصِّرَاطَ)
        final variants = <String>[];
        if (targetWord.length > 2 &&
            (targetWord.startsWith('ءِ') ||
                targetWord.startsWith('ءَ') ||
                targetWord.startsWith('ءُ'))) {
          final noHamzah = targetWord.substring(2);
          variants.add(noHamzah);
          if (noHamzah.length > 2 && noHamzah.startsWith('ه')) {
            variants.add(noHamzah.substring(1));
          }
        }
        if (index < targetWords.length - 1 && targetWord.endsWith('اا') && targetWord.length > 3) {
          variants.add(targetWord.substring(0, targetWord.length - 2));
          for (final v in List<String>.from(variants)) {
            if (v.endsWith('اا') && v.length > 3) {
              variants.add(v.substring(0, v.length - 2));
            }
          }
        }
        for (final variant in variants) {
          final variantEval = evaluateWeighted(variant, detected, level: level);
          final variantSim = (variantEval['similarity'] as num?)?.toDouble() ?? 0.0;
          if (variantSim > wordSim) {
            wordSim = variantSim;
            weightedCost = (variantEval['weighted_distance'] as num?)?.toDouble() ?? weightedCost;
          }
        }

        if (selected.length <= previousPrefixLength) {
          status = finalResult ? 'incorrect' : 'pending';
        } else if (selected.startsWith(exactPrefix)) {
          status = 'correct';
          wordSim = 100.0;
          weightedCost = 0.0;
        } else if (detected.isEmpty) {
          status = finalResult ? 'incorrect' : 'pending';
        } else if (wordSim >= config.passedThreshold) {
          status = 'correct';
        } else if (wordSim < 35) {
          status = finalResult ? 'incorrect' : 'pending';
        } else if (finalResult || index < detectedWords.length - 1) {
          status = wordSim < config.tajweedWarnThreshold ? 'incorrect' : 'uncertain';
        } else {
          status = wordSim < config.tajweedWarnThreshold ? 'incorrect' : 'uncertain';
        }
      }
      segments.add({
        'start': range.$1,
        'end': range.$2,
        'status': status,
        'target': index < targetWords.length ? targetWords[index] : '',
        'detected': index < detectedWords.length ? detectedWords[index] : '',
        'similarity': wordSim,
        'weighted_distance': weightedCost,
      });
    }
    return segments;
  }

  String normalizePostCtcTokens(String value) =>
      PostCtcTokenNormalizer.normalize(value);

  String _normalize(String value) => PostCtcTokenNormalizer.normalize(value);

  _RetrySelection _selectRepeatAware(String target, String prediction) {
    if (target.isEmpty || prediction.isEmpty || prediction.length <= target.length + 1) {
      return _RetrySelection(prediction, const []);
    }
    final slack = (target.length ~/ 3).clamp(2, 6);
    final minimum = (target.length - slack).clamp(1, target.length);
    final maximum = (target.length + slack).clamp(1, prediction.length);
    (int, int, int)? bestScore;
    var bestStart = 0;
    var bestCandidate = prediction;
    for (var start = 0; start < prediction.length; start++) {
      final lastEnd = (start + maximum).clamp(0, prediction.length);
      for (var end = start + minimum; end <= lastEnd; end++) {
        final candidate = prediction.substring(start, end);
        final score = (_align(target, candidate).distance, (candidate.length - target.length).abs(), -start);
        if (bestScore == null || _scoreLess(score, bestScore)) {
          bestScore = score;
          bestStart = start;
          bestCandidate = candidate;
        }
      }
    }
    final prefix = prediction.substring(0, bestStart);
    final minimumPrefix = (target.length ~/ 4).clamp(3, target.length);
    if (bestStart == 0 || prefix.length < minimumPrefix) {
      return _RetrySelection(prediction, const []);
    }
    return _RetrySelection(bestCandidate, [
      {
        'type': 'prefix_superseded',
        'detected': prefix,
        'selected': bestCandidate,
        'note': 'Bacaan awal diabaikan karena ada pengulangan yang lebih cocok.',
      },
    ]);
  }

  bool _scoreLess((int, int, int) left, (int, int, int) right) {
    if (left.$1 != right.$1) return left.$1 < right.$1;
    if (left.$2 != right.$2) return left.$2 < right.$2;
    return left.$3 < right.$3;
  }

  List<String> _splitPredictionByWords(
    List<String> targetWords,
    String prediction,
  ) {
    final memo = <(int, int), _WordSplit>{};
    _WordSplit solve(int wordIndex, int predictionIndex) {
      final key = (wordIndex, predictionIndex);
      final cached = memo[key];
      if (cached != null) return cached;
      if (wordIndex == targetWords.length) {
        return _WordSplit(
          (prediction.length - predictionIndex).toDouble(),
          const [],
        );
      }
      if (predictionIndex >= prediction.length) {
        final remaining = targetWords.length - wordIndex;
        return _WordSplit(0.0, List.filled(remaining, ''));
      }
      final target = targetWords[wordIndex];
      final minimumLength = (target.length - 4).clamp(0, target.length);
      final maximumLength = target.length + 8;
      _WordSplit? best;
      for (var length = minimumLength; length <= maximumLength; length++) {
        final end = predictionIndex + length;
        if (end > prediction.length) continue;
        final segment = prediction.substring(predictionIndex, end);
        final next = solve(wordIndex + 1, end);
        final candidate = _WordSplit(
          _align(target, segment).distance + next.cost,
          [segment, ...next.segments],
        );
        if (best == null || candidate.cost < best.cost) best = candidate;
      }
      final emptyNext = solve(wordIndex + 1, predictionIndex);
      final emptyCandidate = _WordSplit(
        target.length.toDouble() + emptyNext.cost,
        ['', ...emptyNext.segments],
      );
      if (best == null || emptyCandidate.cost < best.cost) best = emptyCandidate;

      final result = best;
      memo[key] = result;
      return result;
    }

    final segments = [...solve(0, 0).segments];
    while (segments.length < targetWords.length) {
      segments.add('');
    }
    return _preferLaterRetrySegments(targetWords, prediction, segments);
  }

  List<String> _preferLaterRetrySegments(
    List<String> targets,
    String prediction,
    List<String> selected,
  ) {
    final positions = <(int, int)?>[];
    var cursor = 0;
    for (final segment in selected) {
      final start = segment.isEmpty ? -1 : prediction.indexOf(segment, cursor);
      if (start < 0) {
        positions.add(null);
      } else {
        positions.add((start, start + segment.length));
        cursor = start + segment.length;
      }
    }
    final improved = [...selected];
    for (var index = 0; index < targets.length; index++) {
      final position = positions[index];
      final current = improved[index];
      if (position == null || current.isEmpty) continue;
      final currentDistance = _align(targets[index], current).distance;
      var nextStart = prediction.length;
      for (final later in positions.skip(index + 1)) {
        if (later != null) {
          nextStart = later.$1;
          break;
        }
      }
      String? bestCandidate;
      (int, int, int)? bestScore;
      final minimum = (targets[index].length - 4).clamp(1, targets[index].length);
      final maximum = (targets[index].length + 8).clamp(1, prediction.length);
      for (var start = position.$2; start < nextStart; start++) {
        if (!_plausibleRetryStart(prediction, start)) continue;
        final lastEnd = (start + maximum).clamp(0, nextStart);
        for (var end = start + minimum; end <= lastEnd; end++) {
          final candidate = prediction.substring(start, end);
          final distance = _align(targets[index], candidate).distance;
          if (distance > currentDistance + 1) continue;
          final score = (
            (candidate.length - targets[index].length).abs(),
            distance,
            -start,
          );
          if (bestScore == null || _scoreLess(score, bestScore)) {
            bestScore = score;
            bestCandidate = candidate;
          }
        }
      }
      if (bestCandidate != null) improved[index] = bestCandidate;
    }
    return improved;
  }

  bool _plausibleRetryStart(String prediction, int start) {
    if (start <= 0 || start >= prediction.length) return true;
    final current = prediction[start];
    final previous = prediction[start - 1];
    final next = start + 1 < prediction.length ? prediction[start + 1] : '';
    if (_diacritics.contains(current)) return false;
    return !(_diacritics.contains(previous) &&
        next.isNotEmpty &&
        !_diacritics.contains(next));
  }

  List<String> _skippedParts(String prediction, List<String> selected) {
    final skipped = <String>[];
    var cursor = 0;
    for (final segment in selected) {
      if (segment.isEmpty) continue;
      final start = prediction.indexOf(segment, cursor);
      if (start < 0) return const [];
      if (start > cursor) skipped.add(prediction.substring(cursor, start));
      cursor = start + segment.length;
    }
    if (cursor < prediction.length) skipped.add(prediction.substring(cursor));
    return skipped.where((part) => part.isNotEmpty).toList();
  }

  LevenshteinResult _align(String reference, String hypothesis) =>
      LevenshteinAligner.align(reference, hypothesis);

  WeightedAlignmentResult _weightedAlign(
    String reference,
    String hypothesis,
    WeightedLevenshteinConfig config,
  ) =>
      WeightedLevenshteinAligner.align(reference, hypothesis, config);

  List<Map<String, dynamic>> _compact(List<Map<String, dynamic>> operations) {
    final result = <Map<String, dynamic>>[];
    Map<String, dynamic>? current;
    for (final operation in operations) {
      if (operation['type'] == 'equal') { current = null; continue; }
      if (current == null || current['type'] != operation['type']) {
        current = Map<String, dynamic>.from(operation);
        result.add(current);
      } else {
        current['target'] = '${current['target']}${operation['target']}';
        current['detected'] = '${current['detected']}${operation['detected']}';
      }
    }
    return result;
  }

  Map<String, dynamic> _interpret(Map<String, dynamic> difference) {
    final type = difference['type'] as String;
    final target = difference['target'] as String;
    final detected = difference['detected'] as String;
    String category = 'phoneme';
    String status = 'warning';
    String message;
    if (type == 'replace' && target.length == 1 && detected.length == 1 &&
        _arabicLetters.contains(target) && _arabicLetters.contains(detected)) {
      category = 'makhraj';
      message = 'Perhatikan makhraj huruf $target. Bunyi terdeteksi seperti $detected.';
    } else if (type == 'replace' && _harakat.containsKey(target) && _harakat.containsKey(detected)) {
      category = 'harakat';
      message = 'Harakat ${_harakat[target]} terdeteksi seperti ${_harakat[detected]}.';
    } else if (_only(target, _longVowels) || _only(detected, _longVowels)) {
      category = 'mad';
      status = type == 'delete' ? 'too_short' : type == 'insert' ? 'too_long' : 'warning';
      message = type == 'delete' ? 'Bacaan mad terdeteksi terlalu pendek.' :
          type == 'insert' ? 'Bacaan mad terdeteksi terlalu panjang.' :
          'Panjang bacaan mad pada bagian ini perlu diperiksa.';
    } else if (_only(target, _ghunnah) || _only(detected, _ghunnah)) {
      category = 'ghunnah';
      status = type == 'delete' ? 'too_short' : type == 'insert' ? 'too_long' : 'warning';
      message = type == 'delete' ? 'Dengung atau tahanan ghunnah terdeteksi terlalu pendek.' :
          type == 'insert' ? 'Dengung atau tahanan ghunnah terdeteksi terlalu panjang.' :
          'Dengung atau tahanan ghunnah pada bagian ini perlu diperiksa.';
    } else if (type == 'delete') {
      category = 'missing'; message = 'Bunyi $target tidak terdeteksi.';
    } else if (type == 'insert') {
      category = 'extra'; message = 'Terdapat bunyi tambahan $detected.';
    } else {
      message = 'Bunyi $target terdeteksi seperti $detected.';
    }
    return {'category': category, 'status': status, 'target': target,
      'detected': detected, 'message': message};
  }

  bool _only(String value, Set<String> allowed) {
    final cleaned = value.split('').where((char) => !_harakat.containsKey(char)).join();
    return cleaned.isNotEmpty && cleaned.split('').every(allowed.contains);
  }

  double _round(double value, int places) =>
      double.parse(value.toStringAsFixed(places));
}

class _RetrySelection {
  const _RetrySelection(this.prediction, this.corrections);
  final String prediction;
  final List<Map<String, dynamic>> corrections;
}

class _WordSplit {
  const _WordSplit(this.cost, this.segments);
  final double cost;
  final List<String> segments;
}
