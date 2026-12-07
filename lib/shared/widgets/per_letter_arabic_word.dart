import 'package:flutter/material.dart';

/// Per-letter highlight status for an Arabic word rendered with full HarfBuzz ligatures intact.
enum LetterHighlightStatus {
  neutral,
  correct,
  warning,
  error,
}

/// Renders a single connected Arabic word using `TextPainter` + `Canvas.clipRect`
/// so individual letter clusters can be colored without ever breaking Arabic ligatures
/// (Rasm Utsmani / LPMQ Isep Misbah).
class PerLetterArabicWord extends StatelessWidget {
  const PerLetterArabicWord({
    super.key,
    required this.word,
    required this.style,
    this.letterStatuses = const {},
    this.letterColors = const {},
    this.correctColor = const Color(0xFF059669),
    this.warningColor = const Color(0xFFD97706),
    this.errorColor = const Color(0xFFDC2626),
  });

  final String word;
  final TextStyle style;

  /// Map of grapheme-cluster index (0-based) -> highlight status.
  final Map<int, LetterHighlightStatus> letterStatuses;

  /// Optional direct map of grapheme-cluster index (0-based) -> exact Color (e.g. LPMQ Tajweed).
  final Map<int, Color> letterColors;
  final Color correctColor;
  final Color warningColor;
  final Color errorColor;

  /// Splits an Arabic word into grapheme clusters (base letter + attached harakat/diacritics).
  static List<(int start, int end)> splitLetterRanges(String word) {
    final ranges = <(int, int)>[];
    final diacriticRegex = RegExp(r'[\u064B-\u065F\u0670\u06D6-\u06ED\u06E5\u06E6]');
    var i = 0;
    while (i < word.length) {
      final start = i;
      i++;
      while (i < word.length && diacriticRegex.hasMatch(word[i])) {
        i++;
      }
      ranges.add((start, i));
    }
    return ranges;
  }

  /// Computes per-cluster highlight statuses by comparing target vs detected phoneme strings.
  static Map<int, LetterHighlightStatus> diffFromPhonemes({
    required String arabicWord,
    required String targetPhonemes,
    required String detectedPhonemes,
  }) {
    final ranges = splitLetterRanges(arabicWord);
    if (ranges.isEmpty) return const {};

    final diacritics = RegExp(r'[\u064B-\u065F\u0670\u06D6-\u06ED\u06E5\u06E6\s]');
    final targetCons = targetPhonemes.replaceAll(diacritics, '');
    final detectedCons = detectedPhonemes.replaceAll(diacritics, '');
    final result = <int, LetterHighlightStatus>{};

    for (var idx = 0; idx < ranges.length; idx++) {
      if (detectedCons.isEmpty) {
        result[idx] = LetterHighlightStatus.error;
        continue;
      }
      final tChar = idx < targetCons.length ? targetCons[idx] : '';
      final dChar = idx < detectedCons.length ? detectedCons[idx] : '';
      if (tChar.isEmpty) {
        result[idx] = LetterHighlightStatus.neutral;
      } else if (tChar == dChar || detectedCons.contains(tChar)) {
        result[idx] = LetterHighlightStatus.correct;
      } else {
        result[idx] = LetterHighlightStatus.error;
      }
    }
    return result;
  }

  /// Bounded cache of laid-out base TextPainters to cut GC churn & boost 60fps Mushaf scroll/paint.
  static final Map<String, TextPainter> _painterCache = {};
  static const int _maxPainterCache = 256;

  static TextPainter _cachedPainter(String word, TextStyle style, Color color) {
    final key = '${word}_${style.fontSize}_${style.fontFamily}_${color.toARGB32()}';
    final existing = _painterCache[key];
    if (existing != null) return existing;
    if (_painterCache.length >= _maxPainterCache) {
      _painterCache.clear();
    }
    final painter = TextPainter(
      text: TextSpan(text: word, style: style.copyWith(color: color)),
      textDirection: TextDirection.rtl,
      maxLines: 1,
    )..layout();
    _painterCache[key] = painter;
    return painter;
  }

  @override
  Widget build(BuildContext context) {
    final baseColor = style.color ?? const Color(0xFF0F172A);
    final painter = _cachedPainter(word, style, baseColor);

    return CustomPaint(
      size: painter.size,
      painter: _PerLetterArabicPainter(
        word: word,
        style: style,
        baseColor: baseColor,
        letterStatuses: letterStatuses,
        letterColors: letterColors,
        correctColor: correctColor,
        warningColor: warningColor,
        errorColor: errorColor,
      ),
    );
  }
}

class _PerLetterArabicPainter extends CustomPainter {
  const _PerLetterArabicPainter({
    required this.word,
    required this.style,
    required this.baseColor,
    required this.letterStatuses,
    required this.letterColors,
    required this.correctColor,
    required this.warningColor,
    required this.errorColor,
  });

  final String word;
  final TextStyle style;
  final Color baseColor;
  final Map<int, LetterHighlightStatus> letterStatuses;
  final Map<int, Color> letterColors;
  final Color correctColor;
  final Color warningColor;
  final Color errorColor;

  @override
  void paint(Canvas canvas, Size size) {
    final basePainter = PerLetterArabicWord._cachedPainter(word, style, baseColor);

    // 1. Paint full connected Arabic word intact (100% HarfBuzz ligatures preserved)
    basePainter.paint(canvas, Offset.zero);

    if (letterStatuses.isEmpty && letterColors.isEmpty) return;

    final ranges = PerLetterArabicWord.splitLetterRanges(word);

    TextPainter painterFor(Color color) =>
        PerLetterArabicWord._cachedPainter(word, style, color);

    final resolvedColors = <int, Color>{...letterColors};
    for (final entry in letterStatuses.entries) {
      final color = switch (entry.value) {
        LetterHighlightStatus.correct => correctColor,
        LetterHighlightStatus.warning => warningColor,
        LetterHighlightStatus.error => errorColor,
        LetterHighlightStatus.neutral => null,
      };
      if (color != null) {
        resolvedColors[entry.key] = color;
      }
    }

    // 2. Overpaint only highlighted letter boxes via clipRect
    for (final entry in resolvedColors.entries) {
      final idx = entry.key;
      if (idx < 0 || idx >= ranges.length) continue;

      final (start, end) = ranges[idx];
      final boxes = basePainter.getBoxesForSelection(
        TextSelection(baseOffset: start, extentOffset: end),
      );
      final overlayPainter = painterFor(entry.value);

      for (final box in boxes) {
        final rect = Rect.fromLTRB(box.left, 0, box.right, size.height);
        canvas.save();
        canvas.clipRect(rect);
        overlayPainter.paint(canvas, Offset.zero);
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PerLetterArabicPainter oldDelegate) {
    return oldDelegate.word != word ||
        oldDelegate.style != style ||
        oldDelegate.baseColor != baseColor ||
        oldDelegate.letterStatuses != letterStatuses ||
        oldDelegate.letterColors != letterColors;
  }
}
