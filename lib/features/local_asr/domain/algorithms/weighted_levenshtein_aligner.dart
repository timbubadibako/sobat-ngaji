import 'dart:math' as math;

import '../entities/weighted_levenshtein_config.dart';
import 'backtracking_aligner.dart';

/// Output of Weighted Levenshtein Distance alignment.
class WeightedAlignmentResult {
  const WeightedAlignmentResult(
    this.weightedDistance,
    this.weightedSimilarity,
    this.operations,
  );

  final double weightedDistance;
  final double weightedSimilarity;
  final List<Map<String, dynamic>> operations;
}

/// Weighted Levenshtein Distance (WLD) dynamic programming aligner
/// with phonetic articulation costs and lower-clamped similarity:
/// Similarity(R, H) = max(0, 1.0 - D(m, n) / max(m, n)) * 100%.
abstract final class WeightedLevenshteinAligner {
  static const _harakat = {'َ', 'ِ', 'ُ'};
  static const _longVowels = {'ا', 'ي', 'و', 'ۦ', 'ۥ'};

  static WeightedAlignmentResult align(
    String reference,
    String hypothesis,
    WeightedLevenshteinConfig config,
  ) {
    final refLen = reference.length;
    final hypLen = hypothesis.length;

    final matrix = List.generate(
      refLen + 1,
      (_) => List<double>.filled(hypLen + 1, 0.0),
    );

    for (var col = 1; col <= hypLen; col++) {
      matrix[0][col] = matrix[0][col - 1] + insCost(hypothesis[col - 1], config);
    }
    for (var row = 1; row <= refLen; row++) {
      matrix[row][0] = matrix[row - 1][0] + delCost(reference[row - 1], config);
    }

    for (var row = 1; row <= refLen; row++) {
      final refChar = reference[row - 1];
      final dCost = delCost(refChar, config);

      for (var col = 1; col <= hypLen; col++) {
        final hypChar = hypothesis[col - 1];
        final deletion = matrix[row - 1][col] + dCost;
        final insertion = matrix[row][col - 1] + insCost(hypChar, config);
        final substitution =
            matrix[row - 1][col - 1] + subCost(refChar, hypChar, config);

        matrix[row][col] =
            [deletion, insertion, substitution].reduce((a, b) => a < b ? a : b);
      }
    }

    final operations = BacktrackingAligner.backtrack(
      matrix: matrix,
      reference: reference,
      hypothesis: hypothesis,
      subCostFn: (r, h) => subCost(r, h, config),
      delCostFn: (r) => delCost(r, config),
      insCostFn: (h) => insCost(h, config),
    );

    final totalDistance = matrix.last.last;
    final maxLen = math.max(refLen, hypLen);
    final denominator = maxLen > 0 ? maxLen.toDouble() : 1.0;
    final similarity =
        ((1.0 - (totalDistance / denominator)).clamp(0.0, 1.0) * 100.0);

    return WeightedAlignmentResult(totalDistance, similarity, operations);
  }

  static double subCost(
    String ref,
    String hyp,
    WeightedLevenshteinConfig config,
  ) {
    if (ref == hyp) return 0.0;
    if (_harakat.contains(ref) && _harakat.contains(hyp)) {
      return config.vowelSubCost;
    }

    final relation = QuranPhoneticTaxonomy.classifyRelation(ref, hyp);
    return switch (relation) {
      PhoneticRelation.identical => 0.0,
      PhoneticRelation.vowelVariation => config.vowelSubCost,
      PhoneticRelation.mutajanisain => config.mutajanisainCost,
      PhoneticRelation.mutaqaribain => config.mutaqaribainCost,
      PhoneticRelation.tajweedMad ||
      PhoneticRelation.tajweedGhunnah =>
        config.tajweedRuleCost,
      PhoneticRelation.mutabaidain => config.mutabaidainCost,
    };
  }

  static double delCost(String ref, WeightedLevenshteinConfig config) {
    if (_longVowels.contains(ref) || ref == 'ٰ' || ref == 'ۦ' || ref == 'ۥ') {
      return config.madDelCost;
    }
    if (_harakat.contains(ref)) {
      return config.vowelSubCost;
    }
    return config.consonantDelCost;
  }

  static double insCost(String hyp, WeightedLevenshteinConfig config) {
    if (hyp == 'ه' || hyp == 'ء' || hyp == 'ـ' || hyp == ' ') {
      return config.noiseInsCost;
    }
    if (_longVowels.contains(hyp) || hyp == 'ٰ') {
      return config.madInsCost;
    }
    if (_harakat.contains(hyp)) {
      return config.vowelSubCost;
    }
    return config.repetitionInsCost;
  }
}
