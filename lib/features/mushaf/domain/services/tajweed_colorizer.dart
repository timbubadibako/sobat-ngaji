import 'package:flutter/material.dart';
import '../entities/quran_page_model.dart';

/// Available Tajweed categories with standard color codes and pedagogical explanations.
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
    Color(0xFFEA580C), // Orange hangat
    'Boleh dibaca 2, 4, atau 6 harakat saat berhenti (waqaf) di akhir ayat.',
  ),
  madWajib(
    'Mad Wajib Muttashil',
    Color(0xFFDC2626), // Vivid Crimson
    'Wajib dibaca panjang 4–5 harakat karena huruf mad bertemu hamzah dalam 1 kata.',
  ),
  madJaiz(
    'Mad Jaiz Munfashil',
    Color(0xFFE11D48), // Rose Red
    'Boleh dibaca 4–5 harakat karena huruf mad bertemu hamzah di lain kata.',
  ),
  madLazim(
    'Mad Lazim (6 Harakat)',
    Color(0xFFB91C1C), // Deep Crimson
    'Wajib dibaca panjang 6 harakat penuh karena huruf mad bertemu sukun asli atau tasydid.',
  ),
  ghunnah(
    'Ghunnah Musyaddadah',
    Color(0xFFD97706), // Amber Gold
    'Wajib didengungkan 2–3 harakat pada huruf Nun (نّ) atau Mim (مّ) bertasydid.',
  ),
  iqlab(
    'Iqlab',
    Color(0xFFBE185D), // Magenta deep
    'Menukar bunyi nun sukun/tanwin menjadi Mim (ditandai tanda ۢ) disertai dengung 2 harakat saat bertemu huruf Ba (ب).',
  ),
  idgham(
    'Idgham Bighunnah',
    Color(0xFF0284C7), // Sky Blue
    'Memasukkan bunyi nun sukun/tanwin ke huruf (ي, ن, م, و) disertai dengung 2 harakat.',
  ),
  ikhfa(
    'Ikhfa Haqiqi / Syafawi',
    Color(0xFF16A34A), // Emerald Green
    'Membaca samar antara Idzhar dan Idgham disertai dengung 2 harakat.',
  ),
  qalqalah(
    'Qalqalah',
    Color(0xFF2563EB), // Royal Blue
    'Memantulkan bunyi huruf (ق, ط, ب, ج, د) saat berharakat sukun atau waqaf.',
  ),
  hamzahWashal(
    'Hamzah Washal',
    Color(0xFF94A3B8), // Slate
    'Dibaca saat di awal kalimat (ibtida\'), namun dilebur saat disambung (washal).',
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
