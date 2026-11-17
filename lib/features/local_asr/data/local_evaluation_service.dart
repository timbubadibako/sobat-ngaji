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

  /// Evaluasi murni Weighted Levenshtein dengan konfigurasi adaptif
  Map<String, dynamic> evaluateWeighted(
    String targetPhoneme,
    String prediction, {
    RecitationLevel level = RecitationLevel.intermediate,
  }) {
    final targetClean = _normalize(targetPhoneme);
    final predictionClean = _normalize(prediction);
    final config = WeightedLevenshteinConfig.fromLevel(level);
    final alignment = _weightedAlign(targetClean, predictionClean, config);
    return {
      'target_clean': targetClean,
      'prediction_clean': predictionClean,
      'level': level.name,
      'weighted_distance': _round(alignment.weightedDistance, 3),
      'similarity': _round(alignment.weightedSimilarity, 2),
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

  List<Map<String, dynamic>> alignPartial({
    required String targetPhoneme,
    required String arabicText,
    required String prediction,
    bool finalResult = false,
  }) {
    final targetWords = targetPhoneme
        .split(RegExp(r'\s+'))
        .map(_normalize)
        .where((word) => word.isNotEmpty)
        .toList();
    final arabicWords = RegExp(r'\S+')
        .allMatches(arabicText)
        .map((match) => (match.start, match.end))
        .toList();
    var selected = _selectRepeatAware(
      _normalize(targetPhoneme),
      _normalize(prediction),
    ).prediction;
    final detectedWords = _splitPredictionByWords(targetWords, selected);
    final segments = <Map<String, dynamic>>[];
    var exactPrefix = '';

    for (var index = 0; index < arabicWords.length; index++) {
      final range = arabicWords[index];
      var status = 'pending';
      if (index < targetWords.length && index < detectedWords.length) {
        final previousPrefixLength = exactPrefix.length;
        exactPrefix += targetWords[index];
        final detected = detectedWords[index];
        final similarity = evaluate(targetWords[index], detected)['similarity'] as double;
        if (selected.length <= previousPrefixLength) {
          status = finalResult ? 'incorrect' : 'pending';
        } else if (selected.startsWith(exactPrefix)) {
          status = 'correct';
        } else if (detected.isEmpty) {
          status = finalResult ? 'incorrect' : 'pending';
        } else if (similarity >= 85) {
          status = 'correct';
        } else if (similarity < 35) {
          status = finalResult ? 'incorrect' : 'pending';
        } else if (finalResult || index < detectedWords.length - 1) {
          status = similarity < 60 ? 'incorrect' : 'uncertain';
        } else {
          status = similarity < 60 ? 'incorrect' : 'uncertain';
        }
      }
      segments.add({
        'start': range.$1,
        'end': range.$2,
        'status': status,
        'target': index < targetWords.length ? targetWords[index] : '',
        'detected': index < detectedWords.length ? detectedWords[index] : '',
        'similarity': index < targetWords.length && index < detectedWords.length
            ? (status == 'correct' && selected.startsWith(exactPrefix)
                ? 100.0
                : (evaluate(targetWords[index], detectedWords[index])['similarity'] as double))
            : 0.0,
      });
    }
    return segments;
  }

  String _normalize(String value) => value.split(RegExp(r'\s+')).join();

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

  _Alignment _align(String reference, String hypothesis) {
    final matrix = List.generate(reference.length + 1, (row) =>
        List.generate(hypothesis.length + 1, (column) => row == 0 ? column : column == 0 ? row : 0));
    for (var row = 1; row <= reference.length; row++) {
      for (var column = 1; column <= hypothesis.length; column++) {
        final replace = reference[row - 1] == hypothesis[column - 1] ? 0 : 1;
        matrix[row][column] = [
          matrix[row - 1][column] + 1,
          matrix[row][column - 1] + 1,
          matrix[row - 1][column - 1] + replace,
        ].reduce((a, b) => a < b ? a : b);
      }
    }
    final operations = <Map<String, dynamic>>[];
    var row = reference.length;
    var column = hypothesis.length;
    while (row > 0 || column > 0) {
      String type;
      String target;
      String detected;
      if (row > 0 && column > 0 && reference[row - 1] == hypothesis[column - 1] &&
          matrix[row][column] == matrix[row - 1][column - 1]) {
        type = 'equal'; target = reference[row - 1]; detected = hypothesis[column - 1]; row--; column--;
      } else if (row > 0 && column > 0 && matrix[row][column] == matrix[row - 1][column - 1] + 1) {
        type = 'replace'; target = reference[row - 1]; detected = hypothesis[column - 1]; row--; column--;
      } else if (row > 0 && matrix[row][column] == matrix[row - 1][column] + 1) {
        type = 'delete'; target = reference[row - 1]; detected = ''; row--;
      } else {
        type = 'insert'; target = ''; detected = hypothesis[column - 1]; column--;
      }
      operations.add({
        'type': type,
        'target': target,
        'detected': detected,
        'target_index': row,
        'prediction_index': column,
      });
    }
    return _Alignment(matrix.last.last, operations.reversed.toList());
  }

  /// Algoritma Weighted Levenshtein Distance dengan Matriks Bobot Fonetik Adaptif
  _WeightedAlignment _weightedAlign(
    String reference,
    String hypothesis,
    WeightedLevenshteinConfig config,
  ) {
    final refLen = reference.length;
    final hypLen = hypothesis.length;

    // Matriks DP ukuran (refLen + 1) x (hypLen + 1)
    final matrix = List.generate(
      refLen + 1,
      (row) => List<double>.filled(hypLen + 1, 0.0),
    );

    // Inisialisasi baris pertama (Insertion dari hipotesis)
    for (var col = 1; col <= hypLen; col++) {
      final hypChar = hypothesis[col - 1];
      final insCost = _calculateInsCost(hypChar, config);
      matrix[0][col] = matrix[0][col - 1] + insCost;
    }

    // Inisialisasi kolom pertama (Deletion dari referensi)
    for (var row = 1; row <= refLen; row++) {
      final refChar = reference[row - 1];
      final delCost = _calculateDelCost(refChar, config);
      matrix[row][0] = matrix[row - 1][0] + delCost;
    }

    // Dynamic Programming Matrix Fill
    for (var row = 1; row <= refLen; row++) {
      final refChar = reference[row - 1];
      final delCost = _calculateDelCost(refChar, config);

      for (var col = 1; col <= hypLen; col++) {
        final hypChar = hypothesis[col - 1];
        final insCost = _calculateInsCost(hypChar, config);
        final subCost = _calculateSubCost(refChar, hypChar, config);

        final deletion = matrix[row - 1][col] + delCost;
        final insertion = matrix[row][col - 1] + insCost;
        final substitution = matrix[row - 1][col - 1] + subCost;

        matrix[row][col] = [deletion, insertion, substitution].reduce((a, b) => a < b ? a : b);
      }
    }

    // Backtracking untuk mengidentifikasi operasi edit
    final operations = <Map<String, dynamic>>[];
    var row = refLen;
    var col = hypLen;

    while (row > 0 || col > 0) {
      if (row > 0 && col > 0) {
        final refChar = reference[row - 1];
        final hypChar = hypothesis[col - 1];
        final subCost = _calculateSubCost(refChar, hypChar, config);
        final current = matrix[row][col];
        final diag = matrix[row - 1][col - 1];

        if ((current - (diag + subCost)).abs() < 1e-6) {
          final isSame = refChar == hypChar;
          operations.add({
            'type': isSame ? 'equal' : 'replace',
            'target': refChar,
            'detected': hypChar,
            'cost': subCost,
            'target_index': row - 1,
            'prediction_index': col - 1,
          });
          row--;
          col--;
          continue;
        }
      }

      if (row > 0) {
        final refChar = reference[row - 1];
        final delCost = _calculateDelCost(refChar, config);
        final current = matrix[row][col];
        final up = matrix[row - 1][col];

        if ((current - (up + delCost)).abs() < 1e-6) {
          operations.add({
            'type': 'delete',
            'target': refChar,
            'detected': '',
            'cost': delCost,
            'target_index': row - 1,
            'prediction_index': col,
          });
          row--;
          continue;
        }
      }

      if (col > 0) {
        final hypChar = hypothesis[col - 1];
        final insCost = _calculateInsCost(hypChar, config);
        operations.add({
          'type': 'insert',
          'target': '',
          'detected': hypChar,
          'cost': insCost,
          'target_index': row,
          'prediction_index': col - 1,
        });
        col--;
      }
    }

    final totalDistance = matrix.last.last;
    final denominator = refLen > 0 ? refLen.toDouble() : 1.0;
    final similarity = ((1.0 - (totalDistance / denominator)).clamp(0.0, 1.0) * 100.0);

    return _WeightedAlignment(
      totalDistance,
      similarity,
      operations.reversed.toList(),
    );
  }

  double _calculateSubCost(String ref, String hyp, WeightedLevenshteinConfig config) {
    if (ref == hyp) return 0.0;

    // Vokal / Harakat
    if (_harakat.containsKey(ref) && _harakat.containsKey(hyp)) {
      return config.vowelSubCost;
    }

    final relation = QuranPhoneticTaxonomy.classifyRelation(ref, hyp);
    switch (relation) {
      case PhoneticRelation.identical:
        return 0.0;
      case PhoneticRelation.vowelVariation:
        return config.vowelSubCost;
      case PhoneticRelation.mutajanisain:
        return config.mutajanisainCost;
      case PhoneticRelation.mutaqaribain:
        return config.mutaqaribainCost;
      case PhoneticRelation.tajweedMad:
      case PhoneticRelation.tajweedGhunnah:
        return config.tajweedRuleCost;
      case PhoneticRelation.mutabaidain:
        return config.mutabaidainCost;
    }
  }

  double _calculateDelCost(String ref, WeightedLevenshteinConfig config) {
    // Mad hilang
    if (_longVowels.contains(ref) || ref == 'ٰ' || ref == 'ۦ' || ref == 'ۥ') {
      return config.madDelCost;
    }
    // Harakat hilang
    if (_harakat.containsKey(ref)) {
      return config.vowelSubCost;
    }
    // Konsonan inti
    return config.consonantDelCost;
  }

  double _calculateInsCost(String hyp, WeightedLevenshteinConfig config) {
    // Noise / desah nafas
    if (hyp == 'ه' || hyp == 'ء' || hyp == 'ـ' || hyp == ' ') {
      return config.noiseInsCost;
    }
    // Mad ekstra
    if (_longVowels.contains(hyp) || hyp == 'ٰ') {
      return config.madInsCost;
    }
    // Harakat ekstra
    if (_harakat.containsKey(hyp)) {
      return config.vowelSubCost;
    }
    return config.repetitionInsCost;
  }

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

class _Alignment {
  const _Alignment(this.distance, this.operations);
  final int distance;
  final List<Map<String, dynamic>> operations;
}

class _WeightedAlignment {
  const _WeightedAlignment(this.weightedDistance, this.weightedSimilarity, this.operations);
  final double weightedDistance;
  final double weightedSimilarity;
  final List<Map<String, dynamic>> operations;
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
