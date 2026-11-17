import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../domain/entities/quran_page_model.dart';
import '../../domain/services/tajweed_colorizer.dart';

/// Card-based list view of verses allowing granular word & sentence color customization.
class AyahColorizerListView extends StatelessWidget {
  const AyahColorizerListView({
    super.key,
    required this.verses,
    required this.wordColorOverrides,
    required this.isTajweedAuto,
    required this.selectedWord,
    required this.onWordTap,
    required this.onSetWordColor,
    required this.onSetAyahColor,
    required this.onOpenStudioPractice,
  });

  final List<QuranVerse> verses;
  final Map<String, Color> wordColorOverrides;
  final bool isTajweedAuto;
  final QuranWord? selectedWord;
  final ValueChanged<QuranWord> onWordTap;
  final void Function(String location, Color? color) onSetWordColor;
  final void Function(QuranVerse verse, Color? color) onSetAyahColor;
  final ValueChanged<QuranVerse> onOpenStudioPractice;

  @override
  Widget build(BuildContext context) {
    if (verses.isEmpty) {
      return const Center(
        child: Text('Tidak ada ayat pada halaman ini.'),
      );
    }

    return ListView.separated(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 120),
      itemCount: verses.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final verse = verses[index];
        final isVerseSelected = selectedWord != null &&
            selectedWord!.location.startsWith('${verse.verseKey}:');

        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isVerseSelected
                  ? const Color(0xFF1E45FB).withValues(alpha: 0.6)
                  : const Color(0xFFE2E8F0),
              width: isVerseSelected ? 1.5 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header bar: [Ayat No] ... [Color Sentence] [Studio AI]
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E45FB).withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Ayat ${verse.verseNumber}',
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                        color: Color(0xFF1E45FB),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    verse.verseKey,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF64748B),
                    ),
                  ),
                  const Spacer(),
                  // Batch Color Ayah Button (Warnai 1 Kalimat Penuh)
                  PopupMenuButton<Color?>(
                    tooltip: 'Warnai 1 Kalimat Ayat Ini',
                    icon: const Icon(Icons.palette_outlined, size: 20, color: Color(0xFF64748B)),
                    onSelected: (color) => onSetAyahColor(verse, color),
                    itemBuilder: (context) => [
                      const PopupMenuItem(
                        value: null,
                        child: Row(
                          children: [
                            Icon(Icons.refresh, size: 16, color: Colors.grey),
                            SizedBox(width: 8),
                            Text('Reset Warna Ayat'),
                          ],
                        ),
                      ),
                      ...TajweedColorizer.customPalette.map(
                        (color) => PopupMenuItem(
                          value: color,
                          child: Row(
                            children: [
                              Container(
                                width: 16,
                                height: 16,
                                decoration: BoxDecoration(
                                  color: color,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: Colors.black12),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text(_colorLabel(color)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  // Practice in AI Studio
                  IconButton(
                    icon: const Icon(Icons.mic_none, size: 20, color: Color(0xFF1E45FB)),
                    tooltip: 'Latih di Studio AI',
                    onPressed: () => onOpenStudioPractice(verse),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Arabic Words Text
              Directionality(
                textDirection: TextDirection.rtl,
                child: Text.rich(
                  TextSpan(
                    children: _buildVerseSpans(verse),
                  ),
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    fontFamily: 'LPMQIsepMisbah',
                    fontFamilyFallback: ['Noto Naskh Arabic', 'Amiri', 'Arial'],
                    fontSize: 22,
                    height: 2.0,
                  ),
                ),
              ),

              // Active Word Customizer Tray (if selected word belongs to this verse)
              if (selectedWord != null &&
                  selectedWord!.location.startsWith('${verse.verseKey}:')) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.color_lens_outlined, size: 16, color: Color(0xFF1E45FB)),
                          const SizedBox(width: 6),
                          Text(
                            'Pilih Warna Kata: "${selectedWord!.textUthmani}"',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1E293B),
                            ),
                          ),
                          const Spacer(),
                          Text(
                            selectedWord!.location,
                            style: const TextStyle(
                              fontSize: 11,
                              color: Color(0xFF94A3B8),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      // Palette Swatches
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: TajweedColorizer.customPalette.map((color) {
                          final isCurrent = wordColorOverrides[selectedWord!.location] == color ||
                              (color == const Color(0xFF1E293B) &&
                                  !wordColorOverrides.containsKey(selectedWord!.location));

                          return InkWell(
                            onTap: () => onSetWordColor(selectedWord!.location, color),
                            borderRadius: BorderRadius.circular(20),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: color.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: isCurrent ? color : Colors.transparent,
                                  width: 2,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 12,
                                    height: 12,
                                    decoration: BoxDecoration(
                                      color: color,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    _colorLabel(color),
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: isCurrent ? FontWeight.w800 : FontWeight.w600,
                                      color: color,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  List<InlineSpan> _buildVerseSpans(QuranVerse verse) {
    final spans = <InlineSpan>[];

    for (final word in verse.words) {
      if (word.isWord) {
        final isSelected = selectedWord?.location == word.location;
        final color = _resolveWordColor(word);

        spans.add(
          TextSpan(
            text: word.textUthmani,
            style: TextStyle(
              color: color,
              backgroundColor: isSelected
                  ? const Color(0xFFCDF22B).withValues(alpha: 0.6)
                  : null,
              fontWeight: isSelected ? FontWeight.w900 : FontWeight.w600,
            ),
            recognizer: TapGestureRecognizer()..onTap = () => onWordTap(word),
          ),
        );
        spans.add(const TextSpan(text: ' '));
      } else if (word.isEnd) {
        spans.add(
          TextSpan(
            text: '\u06DD${word.textUthmani} ',
            style: const TextStyle(
              color: Color(0xFFC5A059),
              fontWeight: FontWeight.w700,
            ),
          ),
        );
      }
    }

    return spans;
  }

  Color _resolveWordColor(QuranWord word) {
    if (wordColorOverrides.containsKey(word.location)) {
      return wordColorOverrides[word.location]!;
    }
    if (isTajweedAuto) {
      return TajweedColorizer.detectRule(word.textUthmani).color;
    }
    return const Color(0xFF1E293B);
  }

  String _colorLabel(Color color) {
    if (color == const Color(0xFF1E293B)) return 'Hitam';
    if (color == const Color(0xFF16A34A)) return 'Hijau';
    if (color == const Color(0xFFDC2626)) return 'Merah';
    if (color == const Color(0xFFD97706)) return 'Kuning';
    if (color == const Color(0xFF2563EB)) return 'Biru';
    if (color == const Color(0xFF7C3AED)) return 'Ungu';
    if (color == const Color(0xFF84CC16)) return 'Volt';
    return 'Warna';
  }
}
