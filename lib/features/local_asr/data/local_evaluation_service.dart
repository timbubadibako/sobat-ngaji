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

  Map<String, dynamic> evaluate(String targetPhoneme, String prediction) {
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
    return {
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
        } else if (finalResult || index < detectedWords.length - 1) {
          status = similarity < 60 ? 'incorrect' : 'uncertain';
        } else {
          status = 'uncertain';
        }
      }
      segments.add({'start': range.$1, 'end': range.$2, 'status': status});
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
      final target = targetWords[wordIndex];
      final remainingWords = targetWords.length - wordIndex - 1;
      final maximumEnd = prediction.length - remainingWords;
      final minimumLength = (target.length - 4).clamp(0, target.length);
      final maximumLength = target.length + 8;
      _WordSplit? best;
      for (var length = minimumLength; length <= maximumLength; length++) {
        final end = predictionIndex + length;
        if (end > maximumEnd || end > prediction.length) continue;
        final segment = prediction.substring(predictionIndex, end);
        final next = solve(wordIndex + 1, end);
        if (next.segments.length != remainingWords) continue;
        final candidate = _WordSplit(
          _align(target, segment).distance + next.cost,
          [segment, ...next.segments],
        );
        if (best == null || candidate.cost < best.cost) best = candidate;
      }
      if (predictionIndex < maximumEnd) {
        final next = solve(wordIndex, predictionIndex + 1);
        if (next.segments.length == targetWords.length - wordIndex) {
          final candidate = _WordSplit(0.5 + next.cost, next.segments);
          if (best == null || candidate.cost < best.cost) best = candidate;
        }
      }
      final result = best ?? const _WordSplit(double.infinity, []);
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
      if (currentDistance == 0) continue;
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
