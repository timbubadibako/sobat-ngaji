/// Standard unweighted Levenshtein Distance (uniform cost = 1.0)
/// using Wagner-Fischer dynamic programming and edit path reconstruction.
class LevenshteinResult {
  const LevenshteinResult(this.distance, this.operations);

  final int distance;
  final List<Map<String, dynamic>> operations;
}

abstract final class LevenshteinAligner {
  static LevenshteinResult align(String target, String prediction) {
    final matrix = List.generate(
      target.length + 1,
      (row) => List<int>.filled(prediction.length + 1, 0),
    );
    for (var row = 0; row <= target.length; row++) {
      matrix[row][0] = row;
    }
    for (var col = 0; col <= prediction.length; col++) {
      matrix[0][col] = col;
    }

    for (var row = 1; row <= target.length; row++) {
      for (var col = 1; col <= prediction.length; col++) {
        final cost = target[row - 1] == prediction[col - 1] ? 0 : 1;
        final deletion = matrix[row - 1][col] + 1;
        final insertion = matrix[row][col - 1] + 1;
        final substitution = matrix[row - 1][col - 1] + cost;
        matrix[row][col] = [deletion, insertion, substitution]
            .reduce((a, b) => a < b ? a : b);
      }
    }

    final operations = <Map<String, dynamic>>[];
    var row = target.length;
    var col = prediction.length;
    while (row > 0 || col > 0) {
      if (row > 0 &&
          col > 0 &&
          target[row - 1] == prediction[col - 1] &&
          matrix[row][col] == matrix[row - 1][col - 1]) {
        operations.add({
          'type': 'equal',
          'target': target[row - 1],
          'detected': prediction[col - 1],
          'target_index': row - 1,
          'prediction_index': col - 1,
        });
        row--;
        col--;
      } else if (row > 0 &&
          col > 0 &&
          matrix[row][col] == matrix[row - 1][col - 1] + 1) {
        operations.add({
          'type': 'replace',
          'target': target[row - 1],
          'detected': prediction[col - 1],
          'target_index': row - 1,
          'prediction_index': col - 1,
        });
        row--;
        col--;
      } else if (row > 0 && matrix[row][col] == matrix[row - 1][col] + 1) {
        operations.add({
          'type': 'delete',
          'target': target[row - 1],
          'detected': '',
          'target_index': row - 1,
          'prediction_index': col,
        });
        row--;
      } else {
        operations.add({
          'type': 'insert',
          'target': '',
          'detected': prediction[col - 1],
          'target_index': row,
          'prediction_index': col - 1,
        });
        col--;
      }
    }
    return LevenshteinResult(matrix.last.last, operations.reversed.toList());
  }
}
