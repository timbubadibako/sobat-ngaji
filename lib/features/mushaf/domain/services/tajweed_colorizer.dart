import 'package:flutter/material.dart';
import '../entities/quran_page_model.dart';

/// Available Tajweed categories aligned with the 6 official colors of
/// Pedoman Tajwid Sistem Warna LPMQ Kementerian Agama RI (2011):
/// Merah (#DC2626), Magenta (#D946EF), Cyan (#06B6D4), Hijau (#16A34A),
/// Biru (#2563EB), Grey (#94A3B8).
enum TajweedRule {
  normal(
    'Normal (Rasm Utsmani)',
    Color(0xFF1E293B),
    'Rasm Utsmani standar.',
  ),
  madThabii(
    'Mad Thabi\'i (Asli)',
    Color(0xFF1E293B), // Tetap warna standar agar tidak mengotori mushaf
    'Panjang 2 harakat wajar pada huruf alif, waw, atau ya sukun.',
  ),
  madAridh(
    'Mad \'Aridh Lissukun',
    Color(0xFF16A34A), // Hijau LPMQ (mad 2/4/6 harakat)
    'Boleh dibaca 2, 4, atau 6 harakat saat berhenti (waqaf) di akhir ayat.',
  ),
  madWajib(
    'Mad Wajib Muttashil',
    Color(0xFF06B6D4), // Cyan LPMQ (5 harakat)
    'Wajib dibaca panjang 4–5 harakat karena huruf mad bertemu hamzah dalam 1 kata.',
  ),
  madJaiz(
    'Mad Jaiz Munfashil',
    Color(0xFF16A34A), // Hijau LPMQ (2 atau 5 harakat)
    'Boleh dibaca 2 atau 4–5 harakat karena huruf mad bertemu hamzah di lain kata.',
  ),
  madLazim(
    'Mad Lazim (6 Harakat)',
    Color(0xFFD946EF), // Magenta LPMQ (6 harakat)
    'Wajib dibaca panjang 6 harakat penuh karena huruf mad bertemu sukun asli atau tasydid.',
  ),
  ghunnah(
    'Ghunnah Musyaddadah',
    Color(0xFFD946EF), // Magenta LPMQ
    'Wajib didengungkan 2 harakat pada huruf Nun (نّ) atau Mim (مّ) bertasydid.',
  ),
  iqlab(
    'Iqlab',
    Color(0xFF06B6D4), // Cyan LPMQ
    'Menukar bunyi nun sukun/tanwin menjadi Mim (ditandai tanda ۢ) disertai dengung 2 harakat saat bertemu huruf Ba (ب).',
  ),
  idgham(
    'Idgham Bighunnah',
    Color(0xFFD946EF), // Magenta LPMQ (Idgham dengan ghunnah)
    'Memasukkan bunyi nun sukun/tanwin ke huruf (ي, ن, م, و) disertai dengung 2 harakat.',
  ),
  idghamBilaghunnah(
    'Idgham Bilaghunnah',
    Color(0xFFDC2626), // Merah LPMQ (Idgham tanpa ghunnah)
    'Memasukkan bunyi nun sukun/tanwin ke huruf Lam (ل) atau Ra (ر) tanpa dengung.',
  ),
  ikhfa(
    'Ikhfa Haqiqi / Syafawi',
    Color(0xFF16A34A), // Hijau LPMQ
    'Membaca samar antara Idzhar dan Idgham disertai dengung 2 harakat.',
  ),
  qalqalah(
    'Qalqalah',
    Color(0xFF2563EB), // Biru LPMQ
    'Memantulkan bunyi huruf (ق, ط, ب, ج, د) saat berharakat sukun atau waqaf.',
  ),
  hamzahWashal(
    'Huruf Tidak Dilafalkan / Hamzah Washal',
    Color(0xFF94A3B8), // Grey LPMQ (K:30)
    'Huruf tidak dilafalkan / dilebur saat disambung (washal).',
  );

  const TajweedRule(this.label, this.color, this.explanation);
  final String label;
  final Color color;
  final String explanation;

  /// Alias kompatibilitas untuk 'mad' lama
  static TajweedRule get mad => madWajib;
}

/// Helper service to detect, resolve and explain Tajweed and Waqf rules on Quran words.
abstract final class TajweedColorizer {
  /// Resolves exact rule by inspecting `<rule class=...>` XML tags from Quran.com or heuristic fallback.
  static TajweedRule resolveRule(QuranWord word) {
    final tajweedXml = word.textUthmaniTajweed;
    if (tajweedXml != null && tajweedXml.isNotEmpty) {
      if (tajweedXml.contains('class=ikhafa')) return TajweedRule.ikhfa;
      if (tajweedXml.contains('class=ghunnah')) return TajweedRule.ghunnah;
      if (tajweedXml.contains('class=iqlab')) return TajweedRule.iqlab;
      if (tajweedXml.contains('class=idgham_ghunnah') || tajweedXml.contains('class=idgham_shafawi')) {
        return TajweedRule.idgham;
      }
      if (tajweedXml.contains('class=qalaqah')) return TajweedRule.qalqalah;
      if (tajweedXml.contains('class=madda_necessary')) return TajweedRule.madLazim;
      if (tajweedXml.contains('class=madda_obligatory')) return TajweedRule.madWajib;
      if (tajweedXml.contains('class=madda_permissible')) return TajweedRule.madAridh;
      if (tajweedXml.contains('class=madda_jaiz')) return TajweedRule.madJaiz;
      if (tajweedXml.contains('class=madda_normal')) return TajweedRule.madThabii;
      if (tajweedXml.contains('class=ham_wasl') || tajweedXml.contains('class=laam_shamsiyah')) {
        return TajweedRule.hamzahWashal;
      }
    }

    // Heuristic fallback if raw Uthmani text only
    return detectRule(word.textUthmani);
  }

  /// Resolves exact per-letter cluster colors (LPMQ 2011) so only the letters
  /// participating in a Tajweed rule are colored, keeping the rest pure black.
  static Map<int, Color> resolveLetterColors(QuranWord word, String rawText) {
    if (rawText.isEmpty) return const {};
    final diacriticRegex = RegExp(r'[\u064B-\u065F\u0670\u06D6-\u06ED\u06E5\u06E6]');
    final clusters = <String>[];
    var i = 0;
    while (i < rawText.length) {
      final start = i;
      i++;
      while (i < rawText.length && diacriticRegex.hasMatch(rawText[i])) {
        i++;
      }
      clusters.add(rawText.substring(start, i));
    }

    final result = <int, Color>{};

    // 1. Parse Quran.com `<rule class=...>...</rule>` XML spans if available
    final xml = word.textUthmaniTajweed;
    if (xml != null && xml.contains('<rule')) {
      final tagRegex = RegExp(r'<rule\s+class=([^>\s]+)>([^<]*)</rule>');
      final cleanXml = xml.replaceAll(RegExp(r'<[^>]+>'), '');
      if (cleanXml.isNotEmpty) {
        var clusterCursor = 0;
        var pos = 0;
        for (final match in tagRegex.allMatches(xml)) {
          final before = xml.substring(pos, match.start).replaceAll(RegExp(r'<[^>]+>'), '');
          clusterCursor += _countClusters(before, diacriticRegex);
          final ruleClass = match.group(1)?.replaceAll('"', '') ?? '';
          final inner = match.group(2) ?? '';
          final spanCount = _countClusters(inner, diacriticRegex);
          final color = _colorForXmlClass(ruleClass);
          if (color != null) {
            for (var k = 0; k < spanCount; k++) {
              final idx = clusterCursor + k;
              if (idx < clusters.length) {
                result[idx] = color;
              }
            }
          }
          clusterCursor += spanCount;
          pos = match.end;
        }
        if (result.isNotEmpty) return result;
      }
    }

    // 2. Fallback heuristic per-letter cluster coloring (LPMQ 2011)
    for (var idx = 0; idx < clusters.length; idx++) {
      final c = clusters[idx];
      if (c.startsWith('ٱ')) {
        result[idx] = TajweedRule.hamzahWashal.color;
      } else if (c.contains('\u0653') || c.contains('ٓ')) {
        result[idx] = rawText.contains('ِّ') ? TajweedRule.madLazim.color : TajweedRule.madWajib.color;
      } else if ((c.startsWith('ن') || c.startsWith('م')) && c.contains('ّ')) {
        result[idx] = TajweedRule.ghunnah.color;
      } else if (c.contains('ۢ') || c.contains('\u06E2')) {
        result[idx] = TajweedRule.iqlab.color;
      } else if (RegExp(r'^[قطبجد]').hasMatch(c) && (c.contains('ْ') || c.contains('ۡ'))) {
        result[idx] = TajweedRule.qalqalah.color;
      }
    }
    return result;
  }

  static int _countClusters(String text, RegExp diacriticRegex) {
    var count = 0;
    var i = 0;
    while (i < text.length) {
      i++;
      while (i < text.length && diacriticRegex.hasMatch(text[i])) {
        i++;
      }
      count++;
    }
    return count;
  }

  static Color? _colorForXmlClass(String ruleClass) {
    if (ruleClass.contains('ikhafa')) return TajweedRule.ikhfa.color;
    if (ruleClass.contains('ghunnah')) return TajweedRule.ghunnah.color;
    if (ruleClass.contains('iqlab')) return TajweedRule.iqlab.color;
    if (ruleClass.contains('idgham_wo_ghunnah')) return TajweedRule.idghamBilaghunnah.color;
    if (ruleClass.contains('idgham')) return TajweedRule.idgham.color;
    if (ruleClass.contains('qalaqah')) return TajweedRule.qalqalah.color;
    if (ruleClass.contains('madda_necessary')) return TajweedRule.madLazim.color;
    if (ruleClass.contains('madda_obligatory')) return TajweedRule.madWajib.color;
    if (ruleClass.contains('madda_permissible')) return TajweedRule.madAridh.color;
    if (ruleClass.contains('madda_jaiz')) return TajweedRule.madJaiz.color;
    if (ruleClass.contains('ham_wasl') || ruleClass.contains('laam_shamsiyah') || ruleClass.contains('slnt')) {
      return TajweedRule.hamzahWashal.color;
    }
    return null;
  }

  /// Detects rule from Arabic diacritics and letters in Uthmani script.
  static TajweedRule detectRule(String text) {
    if (text.isEmpty) return TajweedRule.normal;

    // Mad Lazim (Huruf Mad bertemu Tasydid / Sukun asli dalam satu kata: e.g. الضَّآلِّينَ)
    // Mad Jaiz / Mad Wajib (Maddah wave biasa: \u0653 or \u06E1)
    if (text.contains('\u0653') || text.contains('ٓ')) {
      if (text.contains('لِّينَ') || text.contains('ِّينَ') || text.contains('حَآجَّ')) {
        return TajweedRule.madLazim;
      }
      return TajweedRule.madWajib;
    }

    // Iqlab: Small Meem above or below (\u06E2 or ۢ)
    if (text.contains('ۢ') || text.contains('\u06E2')) {
      return TajweedRule.iqlab;
    }

    // Ghunnah: Nun or Meem with Shaddah (\u0651)
    if (text.contains('نّ') || text.contains('مّ') || (text.contains('ّ') && (text.contains('ن') || text.contains('م')))) {
      return TajweedRule.ghunnah;
    }

    // Qalqalah: Letters (ق, ط, ب, ج, د) with sukun (\u0652 or \u06DF)
    final qalqalahLetters = ['قْ', 'طْ', 'بْ', 'جْ', 'دْ', 'قۡ', 'طۡ', 'بۡ', 'جۡ', 'دۡ'];
    for (final q in qalqalahLetters) {
      if (text.contains(q)) {
        return TajweedRule.qalqalah;
      }
    }

    // Ikhfa check: Nun sukun or Tanwin followed by Ikhfa consonant
    if (text.contains('نْ') || text.contains('ً') || text.contains('ٍ') || text.contains('ٌ')) {
      return TajweedRule.ikhfa;
    }

    return TajweedRule.normal;
  }

  /// Preset color palette available for user word customization.
  static const List<Color> customPalette = [
    Color(0xFF1E293B), // Hitam Utsmani (Default)
    Color(0xFF16A34A), // Hijau Ikhfa
    Color(0xFFDC2626), // Merah Mad Wajib
    Color(0xFFBE185D), // Magenta Iqlab
    Color(0xFFD97706), // Kuning/Amber Ghunnah
    Color(0xFF0284C7), // Biru Idgham
    Color(0xFF7C3AED), // Ungu Highlight
    Color(0xFF84CC16), // Volt Lime AI
  ];
}
