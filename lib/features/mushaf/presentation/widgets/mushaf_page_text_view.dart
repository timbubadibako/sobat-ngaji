import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../../../shared/widgets/per_letter_arabic_word.dart';
import '../../domain/entities/page_reading_state.dart';
import '../../domain/entities/quran_page_model.dart';
import '../../domain/services/arabic_grapheme_segmenter.dart';
import '../../domain/services/lpmq_font_bootstrap.dart';
import '../../domain/services/tajweed_colorizer.dart';

/// Renders a full Mushaf page using the official Ministry of Religious Affairs (Kemenag)
/// LPMQ Isep Misbah font. Glyphs are solid, filled, high-contrast, and authentic.
///
/// Features:
/// - True filled calligraphy (no hollow/scratchy outlines, no dotted circles).
/// - Dynamic runtime font bootstrap into engine via LpmqFontBootstrap.
/// - Pure black (#000000) high-density contrast with FontWeight.w700.
/// - Clean ligature preservation: allows letter-by-letter & tajweed coloring without breaking cursives.
/// - Standalone Waqaf rendering with proper spacing (zero dotted circles) & tap pop-up.
/// - Rub el Hizb (۞) distinct ornament styling.
/// - Edge-to-edge justification with HarfBuzz native text layout.
/// - Canonical Centered Lines (Surah Al-Fatihah & Juz 30 short surah endings).
/// - 15-line standard slot pacing with Surah Headers & Basmalah.
class MushafPageTextView extends StatefulWidget {
  const MushafPageTextView({
    super.key,
    required this.pageData,
    required this.wordColorOverrides,
    required this.isTajweedAuto,
    required this.selectedWord,
    required this.onWordTap,
    this.currentReadingLocation,
    this.liveWordFeedback,
    this.wordEvaluations = const {},
    this.wordDetails = const {},
    this.charColorOverrides = const {},
  });

  final QuranPageData pageData;
  final Map<String, Color> wordColorOverrides;
  final bool isTajweedAuto;
  final QuranWord? selectedWord;
  final ValueChanged<QuranWord> onWordTap;
  final String? currentReadingLocation;
  final Map<String, dynamic>? liveWordFeedback;
  final Map<String, WordFeedbackStatus> wordEvaluations;
  final Map<String, WordEvaluationDetail> wordDetails;
  final Map<String, List<CharColorSpan>> charColorOverrides;

  static const Color kemenagGreen = Color(0xFF1E3A8A);
  static const Color kemenagGold = Color(0xFFC29B38);

  @override
  State<MushafPageTextView> createState() => _MushafPageTextViewState();
}

class _MushafPageTextViewState extends State<MushafPageTextView> {
  static const Color _cobalt = Color(0xFF1E3A8A);
  static const Color _gold = Color(0xFFC29B38);
  static const double _baseFontSize = 24;
  static const int _slots = 15;

  static const List<String> _fontFallback = [
    'LPMQ',
    'LPMQIsepMisbah',
    'Noto Naskh Arabic',
    'Amiri',
    'Traditional Arabic',
    'Arial',
  ];

  static const Map<int, List<int>> _centerAlignedLines = {
    1: [2, 3, 4, 5, 6, 7, 8],
    2: [1, 2, 3, 4, 5],
    255: [2],
    528: [9],
    534: [6],
    545: [6],
    586: [1],
    593: [2],
    594: [5],
    600: [10],
    602: [5, 15],
    603: [10, 15],
    604: [4, 9, 14, 15],
  };

  /// Hanya tanda waqaf aktual mushaf (صلى, قلى, م, لا, ج, tanda tiga titik mu'anaqah).
  /// JANGAN sertakan \u06DF (shifr mustadir / bulatan sukun pada alif) atau tanda tajwid inline lainnya!
  static final RegExp _waqafRegex = RegExp(r'[\u06D6-\u06DC\u06E2]');

  @override
  void initState() {
    super.initState();
    _bootstrapFont();
  }

  Future<void> _bootstrapFont() async {
    if (!LpmqFontBootstrap.isLoaded) {
      final success = await LpmqFontBootstrap.ensureLoaded();
      if (success && mounted) {
        setState(() {});
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final pageNum = widget.pageData.pageNumber;
    final wordsByLine = <int, List<QuranWord>>{};

    for (final verse in widget.pageData.verses) {
      for (final word in verse.words) {
        wordsByLine.putIfAbsent(word.lineNumber, () => []).add(word);
      }
    }
    if (wordsByLine.isEmpty) {
      return const Center(child: Text('Halaman kosong'));
    }

    final lines = List.generate(
      _slots,
      (i) => _buildItems(wordsByLine[i + 1] ?? const []),
    );
    final naturalWidths = lines.map(_naturalWidthAtBase).toList();

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth;

        // Halaman 1 (Al-Fatihah) & Halaman 2 (Awal Al-Baqarah): Opening Illumination Layout
        // Render hanya baris aktif terpusat vertikal di dalam bingkai dalam emas-cobalt
        // dengan font lebih besar agar tidak menyisakan setengah halaman kosong di bawah.
        if (pageNum == 1 || pageNum == 2) {
          final activeIndices = <int>[];
          for (var i = 0; i < _slots; i++) {
            final lineNum = i + 1;
            if (lines[i].isNotEmpty ||
                _specialSlot(lineNum, wordsByLine, _baseFontSize) != null) {
              activeIndices.add(i);
            }
          }
          final activeCount = activeIndices.isEmpty ? 7 : activeIndices.length;
          final innerMaxW = (maxW - 28).clamp(180.0, maxW);
          final innerMaxH = (constraints.maxHeight - 28).clamp(200.0, constraints.maxHeight);
          final openSlotH = (innerMaxH / (activeCount + 1.2)).clamp(28.0, 56.0);
          final widest = naturalWidths.fold<double>(0, (a, b) => a > b ? a : b);
          final widthFit = widest > innerMaxW
              ? _baseFontSize * innerMaxW / widest
              : _baseFontSize * 1.18;
          final heightFit = openSlotH * 0.62;
          final openFontSize = widthFit < heightFit ? widthFit : heightFit;
          final openGap = openFontSize * 0.30;

          return Center(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFDF7),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _gold.withValues(alpha: 0.55),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: _gold.withValues(alpha: 0.08),
                    blurRadius: 12,
                    spreadRadius: 1,
                  ),
                ],
              ),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: _cobalt.withValues(alpha: 0.16),
                    width: 0.9,
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (final idx in activeIndices)
                      SizedBox(
                        height: openSlotH,
                        child: Align(
                          alignment: Alignment.center,
                          child: lines[idx].isEmpty
                              ? (_specialSlot(idx + 1, wordsByLine, openFontSize) ??
                                  const SizedBox())
                              : FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Directionality(
                                    textDirection: TextDirection.rtl,
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        for (var k = 0; k < lines[idx].length; k++) ...[
                                          if (k > 0) SizedBox(width: openGap),
                                          _buildItem(context, lines[idx][k], openFontSize),
                                        ],
                                      ],
                                    ),
                                  ),
                                ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        }

        // Halaman 3-604: Mushaf Pojok 15 baris standar dengan Smart Justify
        // (baris pendek <= 3 kata dipusatkan dengan gap alami agar tidak ketarik renggang).
        final slotH = constraints.maxHeight / _slots;

        final widest = naturalWidths.fold<double>(0, (a, b) => a > b ? a : b);
        final widthFit = widest > maxW ? _baseFontSize * maxW / widest : _baseFontSize;
        final heightFit = slotH * 0.54;
        final fontSize = widthFit < heightFit ? widthFit : heightFit;
        final gap = fontSize * 0.28;

        return Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(_slots, (i) {
            final lineNum = i + 1;
            final items = lines[i];
            Widget child;

            if (items.isEmpty) {
              child = _specialSlot(lineNum, wordsByLine, fontSize) ?? const SizedBox();
            } else {
              final isForceCenter =
                  (_centerAlignedLines[pageNum]?.contains(lineNum) ?? false) ||
                  items.length <= 3;
              final justified = !isForceCenter;

              if (justified) {
                child = SizedBox(
                  width: maxW,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: SizedBox(
                      width: maxW,
                      child: Directionality(
                        textDirection: TextDirection.rtl,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            for (final item in items)
                              _buildItem(context, item, fontSize),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              } else {
                child = FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Directionality(
                    textDirection: TextDirection.rtl,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var k = 0; k < items.length; k++) ...[
                          if (k > 0) SizedBox(width: gap),
                          _buildItem(context, items[k], fontSize),
                        ],
                      ],
                    ),
                  ),
                );
              }
            }

            return SizedBox(
              height: slotH,
              child: Align(alignment: Alignment.center, child: child),
            );
          }),
        );
      },
    );
  }

  List<_LineItem> _buildItems(List<QuranWord> words) {
    final items = <_LineItem>[];
    for (final word in words) {
      if (word.isWord) {
        items.add(_LineItem(word));
      } else if (word.isEnd && items.isNotEmpty) {
        final cleanNum = word.textUthmani.replaceAll(RegExp(r'[^\d\u0660-\u0669]'), '').trim();
        items.last.marker = cleanNum;
      }
    }
    return items;
  }

  TextStyle _wordStyle(double fontSize, {Color? color, Color? bg}) => TextStyle(
        fontFamily: 'LPMQ',
        fontFamilyFallback: _fontFallback,
        fontSize: fontSize,
        fontWeight: FontWeight.w700,
        height: 1.25,
        color: color ?? const Color(0xFF000000),
        backgroundColor: bg,
      );

  double _textWidth(String text, TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.rtl,
    )..layout();
    return painter.width;
  }

  double _naturalWidthAtBase(List<_LineItem> items) {
    if (items.isEmpty) return 0;
    var total = 0.0;
    for (final item in items) {
      total += _textWidth(item.word.textUthmani, _wordStyle(_baseFontSize));
      if (item.marker != null) {
        total += _baseFontSize * 1.1; // Width of ayah badge
      }
    }
    return total + (items.length - 1) * _baseFontSize * 0.28;
  }

  Widget _buildItem(BuildContext context, _LineItem item, double fontSize) {
    final word = item.word;
    final isSelected = widget.selectedWord?.location == word.location;
    final isLive = widget.currentReadingLocation == word.location;
    final evalStatus = widget.wordEvaluations[word.location];

    Color? bg;
    Border? border;

    if (isSelected) {
      bg = const Color(0xFFCDF22B).withValues(alpha: 0.6);
    } else if (isLive) {
      // Kata yang sedang diucapkan: kursor biru safir lembut + subtle border
      bg = const Color(0xFFDBEAFE); // Blue 100
      border = Border.all(color: const Color(0xFF1A56FF), width: 1.2);
    } else if (evalStatus != null) {
      // Kata selesai dievaluasi: Hijau, Orange, Merah seperti di session per ayat
      switch (evalStatus) {
        case WordFeedbackStatus.passed:
          bg = const Color(0xFFDCFCE7); // Green 100
          border = Border.all(color: const Color(0xFF16A34A).withValues(alpha: 0.4), width: 1.0);
          break;
        case WordFeedbackStatus.tajweedWarn:
          bg = const Color(0xFFFFEDD5); // Orange 100
          border = Border.all(color: const Color(0xFFEA580C).withValues(alpha: 0.4), width: 1.0);
          break;
        case WordFeedbackStatus.makhrajError:
          bg = const Color(0xFFFEE2E2); // Red 100
          border = Border.all(color: const Color(0xFFDC2626).withValues(alpha: 0.4), width: 1.0);
          break;
        case WordFeedbackStatus.pending:
        case WordFeedbackStatus.unrecited:
          bg = null;
          border = null;
          break;
      }
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => widget.onWordTap(word),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: bg,
              border: border,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 1.5, vertical: 0.5),
              child: _buildParsedWordText(context, word, fontSize, evalStatus: evalStatus),
            ),
          ),
        ),
        if (item.marker != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: _buildAyahBadge(item.marker!, fontSize),
          ),
      ],
    );
  }

  Widget _buildAyahBadge(String arabicNum, double fontSize) {
    final cleanNum = arabicNum.replaceAll(RegExp(r'[^\d\u0660-\u0669]'), '').trim();
    final size = fontSize * 1.05;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      margin: const EdgeInsets.symmetric(horizontal: 2),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
        border: Border.all(
          color: const Color(0xFFC29B38),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFC29B38).withValues(alpha: 0.2),
            blurRadius: 2,
          ),
        ],
      ),
      child: Container(
        width: size - 3.5,
        height: size - 3.5,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: const Color(0xFFC29B38).withValues(alpha: 0.6),
            width: 0.8,
          ),
        ),
        child: Text(
          cleanNum,
          style: TextStyle(
            fontFamily: 'LPMQ',
            fontFamilyFallback: _fontFallback,
            fontSize: size * 0.42,
            fontWeight: FontWeight.w800,
            color: const Color(0xFF000000),
          ),
        ),
      ),
    );
  }

  Widget _buildParsedWordText(
    BuildContext context,
    QuranWord word,
    double fontSize, {
    WordFeedbackStatus? evalStatus,
  }) {
    var rawText = word.textUthmani.trim();

    // Check if word starts with Rub el Hizb (۞)
    String? rubElHizb;
    if (rawText.startsWith('۞')) {
      rubElHizb = '۞';
      rawText = rawText.substring(1).trim();
    }

    // Check if word ends with Waqaf mark ([\u06D6-\u06DC\u06E2])
    String? waqafSign;
    final waqafMatch = _waqafRegex.firstMatch(rawText);
    if (waqafMatch != null) {
      waqafSign = waqafMatch.group(0);
      rawText = rawText.replaceAll(_waqafRegex, '').trim();
    }

    final spans = <InlineSpan>[];

    // Rub el Hizb ornament
    if (rubElHizb != null) {
      spans.add(
        TextSpan(
          text: '$rubElHizb ',
          style: TextStyle(
            fontFamily: 'LPMQ',
            fontFamilyFallback: _fontFallback,
            fontSize: fontSize * 0.95,
            fontWeight: FontWeight.w700,
            color: const Color(0xFFD97706),
          ),
        ),
      );
    }

    // Check cluster-level coloring (ASR character-level/makhraj/tajwid feedback)
    final clusterHighlights = widget.charColorOverrides[word.location];
    if (clusterHighlights != null && clusterHighlights.isNotEmpty) {
      final clusters = splitWordIntoLetterClusters(rawText);
      for (var i = 0; i < clusters.length; i++) {
        Color clusterColor = const Color(0xFF000000);
        Color? clusterBg;

        for (final highlight in clusterHighlights) {
          if (i >= highlight.startClusterIndex && i <= highlight.endClusterIndex) {
            clusterColor = highlight.color;
            clusterBg = highlight.backgroundColor;
            break;
          }
        }

        spans.add(
          TextSpan(
            text: clusters[i].text,
            style: _wordStyle(fontSize, color: clusterColor, bg: clusterBg),
          ),
        );
      }
    } else {
      // Word / Per-letter backtracking evaluation override (BB-05)
      final detail = widget.wordDetails[word.location];
      final bool renderedPerLetterEval = evalStatus != null &&
          detail != null &&
          (evalStatus == WordFeedbackStatus.tajweedWarn ||
              evalStatus == WordFeedbackStatus.makhrajError);

      final Color wordColor;
      if (renderedPerLetterEval) {
        final letterStatuses = PerLetterArabicWord.diffFromPhonemes(
          arabicWord: rawText,
          targetPhonemes: detail.targetPhonemes,
          detectedPhonemes: detail.detectedPhonemes,
        );
        spans.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: PerLetterArabicWord(
              word: rawText,
              style: _wordStyle(fontSize, color: const Color(0xFF000000)),
              letterStatuses: letterStatuses,
            ),
          ),
        );
        wordColor = const Color(0xFF000000);
      } else if (evalStatus != null) {
        switch (evalStatus) {
          case WordFeedbackStatus.passed:
            wordColor = const Color(0xFF15803D); // Bold green
            break;
          case WordFeedbackStatus.tajweedWarn:
            wordColor = const Color(0xFFC2410C); // Warm orange
            break;
          case WordFeedbackStatus.makhrajError:
            wordColor = const Color(0xFFB91C1C); // Solid red
            break;
          default:
            wordColor = const Color(0xFF000000);
        }
      } else if (widget.wordColorOverrides.containsKey(word.location)) {
        wordColor = widget.wordColorOverrides[word.location]!;
      } else if (widget.isTajweedAuto) {
        final letterColors = TajweedColorizer.resolveLetterColors(word, rawText);
        if (letterColors.isNotEmpty) {
          spans.add(
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: PerLetterArabicWord(
                word: rawText,
                style: _wordStyle(fontSize, color: const Color(0xFF000000)),
                letterColors: letterColors,
              ),
            ),
          );
        } else {
          spans.add(
            TextSpan(
              text: rawText,
              style: _wordStyle(fontSize, color: const Color(0xFF000000)),
            ),
          );
        }
        wordColor = const Color(0xFF000000);
      } else {
        wordColor = const Color(0xFF000000);
      }

      if (!renderedPerLetterEval &&
          (!widget.isTajweedAuto ||
              evalStatus != null ||
              widget.wordColorOverrides.containsKey(word.location))) {
        spans.add(
          TextSpan(
            text: rawText,
            style: _wordStyle(fontSize, color: wordColor),
          ),
        );
      }
    }

    // Waqaf mark (rendered with space to eliminate dotted circle completely!)
    if (waqafSign != null) {
      spans.add(
        TextSpan(
          text: ' $waqafSign',
          style: TextStyle(
            fontFamily: 'LPMQ',
            fontFamilyFallback: _fontFallback,
            fontSize: fontSize * 0.85,
            fontWeight: FontWeight.w700,
            color: const Color(0xFFD32F2F),
          ),
          recognizer: TapGestureRecognizer()
            ..onTap = () => _showWaqafDialog(context, waqafSign!),
        ),
      );
    }

    return RichText(
      textDirection: TextDirection.rtl,
      textHeightBehavior: const TextHeightBehavior(
        applyHeightToFirstAscent: false,
        applyHeightToLastDescent: false,
      ),
      text: TextSpan(
        style: _wordStyle(fontSize),
        children: spans,
      ),
    );
  }

  void _showWaqafDialog(BuildContext context, String sign) {
    final explanation = switch (sign) {
      '\u06D6' => 'Waqaf Shala (Al-Washlu Aula): Lebih utama meneruskan bacaan.',
      '\u06D7' => 'Waqaf Qala (Al-Waqfu Aula): Lebih utama berhenti.',
      '\u06D8' => 'Waqaf Lazim (Mim): Wajib berhenti.',
      '\u06D9' => 'Waqaf Laa: Dilarang berhenti (kecuali akhir ayat).',
      '\u06DA' => 'Waqaf Jaiz (Jim): Boleh berhenti atau meneruskan bacaan.',
      '\u06DB' => 'Waqaf Mu\'anaqah: Berhenti pada salah satu tanda titik tiga.',
      _ => 'Tanda Waqaf / Kaidah Bacaan Kemenag RI.',
    };

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              sign,
              style: const TextStyle(
                fontFamily: 'LPMQ',
                fontSize: 48,
                color: Color(0xFFD32F2F),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              explanation,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Color(0xFF1E293B),
              ),
            ),
            const SizedBox(height: 18),
          ],
        ),
      ),
    );
  }

  Widget? _specialSlot(int slot, Map<int, List<QuranWord>> wordsByLine, double fontSize) {
    // Check if slot 1 on page 1 is Al-Fatihah header
    if (widget.pageData.pageNumber == 1 && slot == 1) {
      return _buildSurahHeader(1, fontSize);
    }

    int? next;
    for (var n = slot + 1; n <= _slots; n++) {
      if (wordsByLine[n]?.isNotEmpty ?? false) {
        next = n;
        break;
      }
    }
    if (next == null) return null;

    final parts = wordsByLine[next]!.first.location.split(':');
    if (parts.length < 3 || parts[1] != '1' || parts[2] != '1') return null;
    final surah = int.tryParse(parts[0]);
    if (surah == null) return null;

    final hasBismillah = surah != 1 && surah != 9;
    final distance = next - slot;
    if (distance == 1) {
      return hasBismillah ? _buildBismillah(fontSize) : _buildSurahHeader(surah, fontSize);
    }
    if (distance == 2 && hasBismillah) return _buildSurahHeader(surah, fontSize);
    return null;
  }

  Widget _buildSurahHeader(int surah, double fontSize) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 2, horizontal: 2),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: const Color(0xFFFFFDF8),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _gold, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: _gold.withValues(alpha: 0.12),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Badge nomor surat kecil
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
            decoration: BoxDecoration(
              color: _cobalt.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              'Surat $surah',
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: _cobalt,
              ),
            ),
          ),

          // Kaligrafi Nama Surat Arab
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              QuranSurahTable.getArabicName(surah),
              style: TextStyle(
                fontFamily: 'LPMQ',
                fontFamilyFallback: _fontFallback,
                fontSize: fontSize * 0.88,
                fontWeight: FontWeight.w800,
                color: _cobalt,
              ),
            ),
          ),

          // Penyeimbang simetri
          const SizedBox(width: 44),
        ],
      ),
    );
  }

  Widget _buildBismillah(double fontSize) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
        style: TextStyle(
          fontFamily: 'LPMQ',
          fontFamilyFallback: _fontFallback,
          fontSize: fontSize * 0.95,
          fontWeight: FontWeight.w700,
          height: 1.45,
          color: const Color(0xFF000000),
        ),
      ),
    );
  }
}

class _LineItem {
  _LineItem(this.word);

  final QuranWord word;
  String? marker;
}
