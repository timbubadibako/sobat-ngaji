/// Tingkat kemahiran tilawah santri (Adaptive Persona)
enum RecitationLevel {
  beginner('Pemula', 'Fokus kelancaran membaca & harakat dasar'),
  intermediate('Menengah', 'Fokus kaidah tajwid (Mad, Ghunnah, Idgham)'),
  advanced('Mahir', 'Standar Talaqqi: presisi fonetik makhraj & sifat');

  const RecitationLevel(this.label, this.description);
  final String label;
  final String description;
}

/// Definisi bobot operasi Weighted Levenshtein
class WeightedLevenshteinConfig {
  const WeightedLevenshteinConfig({
    required this.level,
    required this.vowelSubCost,
    required this.mutajanisainCost,
    required this.mutaqaribainCost,
    required this.tajweedRuleCost,
    required this.mutabaidainCost,
    required this.consonantDelCost,
    required this.madDelCost,
    required this.noiseInsCost,
    required this.madInsCost,
    required this.repetitionInsCost,
    required this.passedThreshold,
    required this.tajweedWarnThreshold,
  });

  final RecitationLevel level;
  final double vowelSubCost;
  final double mutajanisainCost;
  final double mutaqaribainCost;
  final double tajweedRuleCost;
  final double mutabaidainCost;
  final double consonantDelCost;
  final double madDelCost;
  final double noiseInsCost;
  final double madInsCost;
  final double repetitionInsCost;
  final double passedThreshold;
  final double tajweedWarnThreshold;

  /// Profil konfigurasi berdasarkan level kemahiran siswa
  factory WeightedLevenshteinConfig.fromLevel(RecitationLevel level) {
    switch (level) {
      case RecitationLevel.beginner:
        return const WeightedLevenshteinConfig(
          level: RecitationLevel.beginner,
          vowelSubCost: 0.15,
          mutajanisainCost: 0.10,
          mutaqaribainCost: 0.25,
          tajweedRuleCost: 0.20,
          mutabaidainCost: 1.00,
          consonantDelCost: 1.00,
          madDelCost: 0.20,
          noiseInsCost: 0.20,
          madInsCost: 0.20,
          repetitionInsCost: 0.80,
          passedThreshold: 70.0,
          tajweedWarnThreshold: 50.0,
        );
      case RecitationLevel.intermediate:
        return const WeightedLevenshteinConfig(
          level: RecitationLevel.intermediate,
          vowelSubCost: 0.30,
          mutajanisainCost: 0.35,
          mutaqaribainCost: 0.60,
          tajweedRuleCost: 0.75,
          mutabaidainCost: 1.00,
          consonantDelCost: 1.00,
          madDelCost: 0.50,
          noiseInsCost: 0.30,
          madInsCost: 0.40,
          repetitionInsCost: 0.90,
          passedThreshold: 80.0,
          tajweedWarnThreshold: 60.0,
        );
      case RecitationLevel.advanced:
        return const WeightedLevenshteinConfig(
          level: RecitationLevel.advanced,
          vowelSubCost: 0.50,
          mutajanisainCost: 0.70,
          mutaqaribainCost: 0.85,
          tajweedRuleCost: 0.85,
          mutabaidainCost: 1.00,
          consonantDelCost: 1.00,
          madDelCost: 0.80,
          noiseInsCost: 0.40,
          madInsCost: 0.60,
          repetitionInsCost: 1.00,
          passedThreshold: 90.0,
          tajweedWarnThreshold: 75.0,
        );
    }
  }
}

/// Taksonomi Rumpun Makharijul Huruf & Matriks Kedekatan Fonetik
class QuranPhoneticTaxonomy {
  QuranPhoneticTaxonomy._();

  /// 1. Al-Halq (Tenggorokan)
  static const halqDeep = {'ء', 'ه'};
  static const halqMid = {'ع', 'ح'};
  static const halqHigh = {'غ', 'خ'};

  /// 2. Al-Lisan (Lidah)
  static const lisanDeep = {'ق', 'ك'};
  static const lisanMid = {'ج', 'ش', 'ي'};
  static const lisanSide = {'ض'};
  static const lisanTipEdge = {'ل', 'ن', 'ر'};
  static const lisanGigiAtas = {'ط', 'د', 'ت'};
  static const lisanGigiBawah = {'ص', 'ز', 'س'};
  static const lisanUjungGigi = {'ظ', 'ذ', 'ث'};

  /// 3. Asy-Syafatain (Bibir)
  static const syafatainGigi = {'ف'};
  static const syafatainBibir = {'ب', 'م', 'و'};

  /// 4. Al-Jauf & Mad Tokens
  static const jaufMad = {'ا', 'و', 'ي', 'ٰ', 'ۥ', 'ۦ', 'aa', 'uu', 'ii'};

  /// 5. Al-Khaisyum & Ghunnah
  static const khaisyumGhunnah = {'ن', 'م', 'ں', '۾'};

  /// Pasangan Mutajanisain (Titik kontak makhraj sama, beda sifat/tebal-tipis)
  static const List<Set<String>> mutajanisainGroups = [
    {'ط', 'د', 'ت'},
    {'ظ', 'ذ', 'ث'},
    {'ص', 'ز', 'س'},
    {'غ', 'خ'},
    {'ع', 'ح'},
    {'ء', 'ه'},
    {'ب', 'م', 'و'},
  ];

  /// Pasangan Mutaqaribain (Satu organ besar, titik bergeser)
  static const List<Set<String>> mutaqaribainGroups = [
    {'ق', 'ك'},
    {'ل', 'ن', 'ر'},
    {'ج', 'ش', 'ي'},
    {'ض', 'ط'},
    {'س', 'ش'},
    {'ث', 'س'},
    {'ذ', 'ز'},
  ];

  /// Tentukan jenis relasi fonetik antara dua karakter
  static PhoneticRelation classifyRelation(String ref, String hyp) {
    if (ref == hyp) return PhoneticRelation.identical;

    // Periksa apakah mutajanisain
    for (final group in mutajanisainGroups) {
      if (group.contains(ref) && group.contains(hyp)) {
        return PhoneticRelation.mutajanisain;
      }
    }

    // Periksa apakah mutaqaribain
    for (final group in mutaqaribainGroups) {
      if (group.contains(ref) && group.contains(hyp)) {
        return PhoneticRelation.mutaqaribain;
      }
    }

    // Periksa mad & harakat
    if (jaufMad.contains(ref) && jaufMad.contains(hyp)) {
      return PhoneticRelation.tajweedMad;
    }
    if (khaisyumGhunnah.contains(ref) && khaisyumGhunnah.contains(hyp)) {
      return PhoneticRelation.tajweedGhunnah;
    }

    // Beda organ total
    return PhoneticRelation.mutabaidain;
  }
}

enum PhoneticRelation {
  identical,
  vowelVariation,
  mutajanisain,
  mutaqaribain,
  tajweedMad,
  tajweedGhunnah,
  mutabaidain,
}
