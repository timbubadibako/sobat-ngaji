/// Backtracking alignment O(m + n) over a weighted DP matrix with floating-point epsilon (1e-6).
/// Maps edit operations to visual feedback labels:
///   - MATCH        -> GREEN
///   - SUBSTITUTION -> RED
///   - DELETION     -> YELLOW (mad/ghunnah) or RED (core consonant)
///   - INSERTION    -> GRAY
abstract final class BacktrackingAligner {
  static const double _epsilon = 1e-6;
  static const _longVowels = {'ا', 'ي', 'و', 'ۦ', 'ۥ', 'ٰ'};
  static const _ghunnah = {'ن', 'م', 'ں', '۾'};

  static List<Map<String, dynamic>> backtrack({
    required List<List<double>> matrix,
    required String reference,
    required String hypothesis,
    required double Function(String ref, String hyp) subCostFn,
    required double Function(String ref) delCostFn,
    required double Function(String hyp) insCostFn,
  }) {
    final operations = <Map<String, dynamic>>[];
    var row = reference.length;
    var col = hypothesis.length;

    while (row > 0 || col > 0) {
      if (row > 0 && col > 0) {
        final refChar = reference[row - 1];
        final hypChar = hypothesis[col - 1];
        final subCost = subCostFn(refChar, hypChar);
        final current = matrix[row][col];
        final diag = matrix[row - 1][col - 1];

        if ((current - (diag + subCost)).abs() < _epsilon) {
          final isSame = refChar == hypChar;
          operations.add({
            'type': isSame ? 'equal' : 'replace',
            'color': isSame ? 'GREEN' : 'RED',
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
        final delCost = delCostFn(refChar);
        final current = matrix[row][col];
        final up = matrix[row - 1][col];

        if ((current - (up + delCost)).abs() < _epsilon) {
          final isMadOrGhunnah =
              _longVowels.contains(refChar) || _ghunnah.contains(refChar);
          operations.add({
            'type': 'delete',
            'color': isMadOrGhunnah ? 'YELLOW' : 'RED',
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
        final insCost = insCostFn(hypChar);
        operations.add({
          'type': 'insert',
          'color': 'GRAY',
          'target': '',
          'detected': hypChar,
          'cost': insCost,
          'target_index': row,
          'prediction_index': col - 1,
        });
        col--;
      }
    }

    return operations.reversed.toList();
  }
}
