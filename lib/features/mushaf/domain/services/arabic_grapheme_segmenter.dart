import 'package:flutter/material.dart';

/// Segmen cluster satu huruf dasar Arab beserta harakat/tanda baca yang menempel padanya.
class ArabicSegment {
  const ArabicSegment({
    required this.text,
    required this.startIndex,
    required this.endIndex,
  });

  final String text;
  final int startIndex;
  final int endIndex;
}

/// Rentang warna untuk evaluasi tajwid/makhraj dinamis per cluster huruf.
class CharColorSpan {
  const CharColorSpan({
    required this.startClusterIndex,
    required this.endClusterIndex,
    required this.color,
    this.backgroundColor,
  });

  final int startClusterIndex;
  final int endClusterIndex;
  final Color color;
  final Color? backgroundColor;
}

/// Memecah kata Arab menjadi unit cluster huruf dasar + harakat/tanda waqaf yang menempel.
/// Memastikan pemotongan Unicode aman tanpa memutus ligatur kaligrafi di HarfBuzz.
List<ArabicSegment> splitWordIntoLetterClusters(String word) {
  final clusters = <ArabicSegment>[];
  final runes = word.runes.toList();

  if (runes.isEmpty) return clusters;

  int clusterStart = 0;
  final currentCluster = StringBuffer();

  bool isCombiningMark(int rune) {
    // Rentang Unicode harakat, tajwid, dan tanda waqaf Arab (standar Kemenag LPMQ)
    return (rune >= 0x064B && rune <= 0x065F) || // Harakat standar
        (rune == 0x0670) || // Alif khanjariyah (Fathah berdiri)
        (rune >= 0x06D6 && rune <= 0x06ED) || // Tanda waqaf & tajwid Quran
        (rune >= 0x08F0 && rune <= 0x08FF); // Extended Arabic diacritics
  }

  for (var i = 0; i < runes.length; i++) {
    final rune = runes[i];
    if (i > 0 && !isCombiningMark(rune)) {
      clusters.add(
        ArabicSegment(
          text: currentCluster.toString(),
          startIndex: clusterStart,
          endIndex: i,
        ),
      );
      currentCluster.clear();
      clusterStart = i;
    }
    currentCluster.writeCharCode(rune);
  }

  if (currentCluster.isNotEmpty) {
    clusters.add(
      ArabicSegment(
        text: currentCluster.toString(),
        startIndex: clusterStart,
        endIndex: runes.length,
      ),
    );
  }

  return clusters;
}
