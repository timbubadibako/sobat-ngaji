import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../app/theme.dart';

/// Semantic status of a Quranic word evaluation.
enum QuranWordStatus {
  normal,
  approved,
  tajweedWarn,
  makhrajError,
}

/// Representation of a single word in an interactive Quran verse.
class QuranWordItem {
  const QuranWordItem({
    required this.text,
    this.status = QuranWordStatus.normal,
    this.note,
    this.payload,
  });

  final String text;
  final QuranWordStatus status;
  final String? note;
  final Object? payload;
}

/// Standard Quranic verse renderer conforming to the LPMQ Kemenag RI specification.
///
/// Uses [Text.rich] and [TextSpan] under an RTL [Directionality] to preserve
/// Arabic cursive character connections (HarfBuzz font shaper) while enabling
/// individual word-level tap interactions, background highlights, and bottom underlines.
class InteractiveQuranAyah extends StatelessWidget {
  const InteractiveQuranAyah({
    required this.words,
    required this.ayahNumber,
    this.onWordTap,
    this.fontSize = 28.0,
    this.lineHeight = 2.2,
    this.textAlign = TextAlign.justify,
    this.activeWordText,
    super.key,
  });

  final List<QuranWordItem> words;
  final int ayahNumber;
  final void Function(QuranWordItem word)? onWordTap;
  final double fontSize;
  final double lineHeight;
  final TextAlign textAlign;
  final String? activeWordText;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Text.rich(
        TextSpan(
          children: [
            for (final word in words) ...[
              TextSpan(
                text: word.text,
                style: TextStyle(
                  fontFamily: 'LPMQIsepMisbah',
                  fontFamilyFallback: const [
                    'Noto Naskh Arabic',
                    'Amiri',
                    'Traditional Arabic',
                    'Arial',
                  ],
                  fontSize: fontSize,
                  height: lineHeight,
                  color: _textColor(word.status),
                  backgroundColor: _badgeColor(word.status, word.text == activeWordText),
                  decoration: _textDecoration(word.status),
                  decorationColor: _underlineColor(word.status),
                  decorationThickness: 2.5,
                ),
                recognizer: onWordTap == null
                    ? null
                    : (TapGestureRecognizer()..onTap = () => onWordTap!(word)),
              ),
              const TextSpan(text: ' '),
            ],
            // End of Ayah circular calligraphic ornament (LPMQ Kemenag standard: \u06DD + Arabic numerals)
            TextSpan(
              text: '\u06DD${_toArabicNumber(ayahNumber)} ',
              style: TextStyle(
                fontFamily: 'LPMQIsepMisbah',
                fontFamilyFallback: const [
                  'Noto Naskh Arabic',
                  'Amiri',
                  'Traditional Arabic',
                  'Arial',
                ],
                fontSize: fontSize * 0.85,
                color: const Color(0xFFD97706),
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        textAlign: textAlign,
      ),
    );
  }

  Color _textColor(QuranWordStatus status) => switch (status) {
    QuranWordStatus.makhrajError => const Color(0xFFDC2626), // Vivid Crimson
    QuranWordStatus.tajweedWarn => const Color(0xFFB45309),  // Deep Amber
    QuranWordStatus.approved => const Color(0xFF15803D),     // Deep Emerald / Volt Dark
    QuranWordStatus.normal => AppColors.ink,
  };

  Color? _badgeColor(QuranWordStatus status, bool isActive) {
    if (isActive) {
      return const Color(0xFFCDF22B).withValues(alpha: 0.55); // High-contrast active selection (Volt Lime)
    }
    return switch (status) {
      QuranWordStatus.makhrajError => const Color(0xFFFEE2E2), // Soft Rose tint
      QuranWordStatus.tajweedWarn => const Color(0xFFFEF3C7),  // Soft Amber tint
      QuranWordStatus.approved => const Color(0xFFDCFCE7),     // Soft Mint/Volt tint
      QuranWordStatus.normal => null,
    };
  }

  TextDecoration _textDecoration(QuranWordStatus status) => switch (status) {
    QuranWordStatus.makhrajError => TextDecoration.underline,
    QuranWordStatus.tajweedWarn => TextDecoration.underline,
    _ => TextDecoration.none,
  };

  Color _underlineColor(QuranWordStatus status) => switch (status) {
    QuranWordStatus.makhrajError => const Color(0xFFDC2626),
    QuranWordStatus.tajweedWarn => const Color(0xFFCA8A04),
    _ => Colors.transparent,
  };

  static String _toArabicNumber(int number) {
    return number.toString().replaceAllMapped(
      RegExp(r'[0-9]'),
      (m) => String.fromCharCode(0x0660 + int.parse(m[0]!)),
    );
  }
}
