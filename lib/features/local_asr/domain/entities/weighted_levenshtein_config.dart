/// Tingkat kemahiran tilawah siswa (Adaptive Persona).
/// Profil default pengujian skripsi MAN 1 Kuningan adalah [RecitationLevel.intermediate].
enum RecitationLevel {
  beginner('Pemula', 'Fokus kelancaran membaca & harakat dasar'),
  intermediate('Menengah', 'Standar Riset MAN 1 (Tabel 3.3 SUP: Makhraj, Mad, Ghunnah)'),
  advanced('Mahir', 'Standar Talaqqi Ketat: presisi artikulasi makhraj & tajwid');

  const RecitationLevel(this.label, this.description);
  final String label;
  final String description;
}

/// [SUP Tabel 3.4] Pemetaan Kategori Capaian Skor Evaluasi Tartil.
/// - Mumtaz : S >= 85.0% (Hijau / Lulus)
/// - Jayyid : 70.0% <= S < 85.0% (Kuning / Lulus Bersyarat, baseline kelulusan biner S >= 80.0%)
/// - Dha'if : S < 70.0% (Merah / Remedial)
enum TajweedGrade {
  mumtaz('Mumtaz', 'Sangat Baik / Tartil', true),
  jayyid('Jayyid', 'Cukup / Perlu Perhatian', true),
  dhaif("Dha'if", 'Kurang / Perlu Latihan', false);

  const TajweedGrade(this.label, this.description, this.isPassingBand);
  final String label;
  final String description;
  final bool isPassingBand;

  static TajweedGrade fromSimilarity(double similarity) {
    if (similarity >= 85.0) return TajweedGrade.mumtaz;
    if (similarity >= 70.0) return TajweedGrade.jayyid;
    return TajweedGrade.dhaif;
  }
}

/// [SUP Subbab 3.4.2 / Tabel 3.3] Definisi Parameter Bobot Operasi Weighted Levenshtein Distance.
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

  /// C_vowel: Substitusi harakat vokal pendek (fathah/kasrah/dhammah).
  final double vowelSubCost;

  /// C_sejenis (Mutajanisain): Konsonan satu titik makhraj sama, beda sifat (misal ت ↔ ط, ت ↔ د, ع ↔ ح).
  final double mutajanisainCost;

  /// C_dekat (Mutaqaribain): Konsonan titik makhraj berdekatan (misal ش ↔ س, ج ↔ ز, ع ↔ ء, ح ↔ هـ, ض ↔ د, ق ↔ ك).
  final double mutaqaribainCost;

  /// C_sub_mad: Substitusi token pemanjangan mad/ghunnah berlebih atau tidak sesuai takaran.
  final double tajweedRuleCost;

  /// C_fatal (Mutaba'idain): Konsonan berbeda jauh daerah makhrajnya (Lahn Jali fatal).
  final double mutabaidainCost;

  /// C_del_core: Delesi huruf konsonan inti.
  final double consonantDelCost;

  /// C_del_mad: Delesi token pemanjangan mad thabi'i / ghunnah (pemendekan 2 -> 1 harakat).
  final double madDelCost;

  /// C_ins_noise: Insersi derau / desah nafas ringan mikrofon (ه, ء, ـ).
  final double noiseInsCost;

  /// C_sub_mad / insersi mad ekstra berlebih.
  final double madInsCost;

  /// C_ins_core: Insersi konsonan asing / pengulangan di luar derau nafas ringan.
  final double repetitionInsCost;

  /// Ambang batas kelulusan biner sistem (Confusion Matrix baseline = 80.0%).
  final double passedThreshold;

  /// Ambang batas bawah kategori Jayyid / Warning (Tabel 3.4 = 70.0%).
  final double tajweedWarnThreshold;

  /// Profil konfigurasi bobot berdasarkan level kemahiran siswa.
  factory WeightedLevenshteinConfig.fromLevel(RecitationLevel level) {
    switch (level) {
      case RecitationLevel.beginner:
        return const WeightedLevenshteinConfig(
          level: RecitationLevel.beginner,
          vowelSubCost: 0.20,
          mutajanisainCost: 0.25,
          mutaqaribainCost: 0.40,
          tajweedRuleCost: 0.80,
          mutabaidainCost: 1.20,
          consonantDelCost: 1.00,
          madDelCost: 0.70,
          noiseInsCost: 0.10,
          madInsCost: 0.70,
          repetitionInsCost: 0.80,
          passedThreshold: 70.0,
          tajweedWarnThreshold: 55.0,
        );
      case RecitationLevel.intermediate:
        // [SUP Tabel 3.3 & Tabel 3.4] Konfigurasi Resmi Penelitian MAN 1 Kuningan
        return const WeightedLevenshteinConfig(
          level: RecitationLevel.intermediate,
          vowelSubCost: 0.30,      // C_vowel
          mutajanisainCost: 0.40,  // C_sejenis (Mutajanisain: 1 makhraj sama beda sifat)
          mutaqaribainCost: 0.60,  // C_dekat   (Mutaqaribain: makhraj berdekatan)
          tajweedRuleCost: 1.50,   // C_sub_mad (Substitusi mad berlebih)
          mutabaidainCost: 1.50,   // C_fatal   (Mutaba'idain: Lahn Jali fatal)
          consonantDelCost: 1.00,  // C_del_core
          madDelCost: 1.20,        // C_del_mad (Pemendekan mad thabi'i / ghunnah)
          noiseInsCost: 0.15,      // C_ins_noise
          madInsCost: 1.50,        // C_sub_mad (Insersi mad berlebih)
          repetitionInsCost: 1.00, // C_ins_core
          passedThreshold: 80.0,   // Baseline kelulusan biner Confusion Matrix (S >= 80%)
          tajweedWarnThreshold: 70.0, // Batas bawah Jayyid (70% <= S < 85%)
        );
      case RecitationLevel.advanced:
        return const WeightedLevenshteinConfig(
          level: RecitationLevel.advanced,
          vowelSubCost: 0.45,
          mutajanisainCost: 0.65,
          mutaqaribainCost: 0.85,
          tajweedRuleCost: 1.50,
          mutabaidainCost: 1.50,
          consonantDelCost: 1.00,
          madDelCost: 1.40,
          noiseInsCost: 0.25,
          madInsCost: 1.50,
          repetitionInsCost: 1.00,
          passedThreshold: 85.0,   // Standar Mumtaz (S >= 85%)
          tajweedWarnThreshold: 75.0,
        );
    }
  }
}

/// [SUP Subbab 2.2.1 & 3.3.2] Taksonomi 5 Daerah Makharijul Huruf &
/// Matriks Kedekatan Fonetik termasuk seluruh 6 Pasangan Kritis MAN 1 Kuningan:
/// 1. Syin–Sin (ش–س)  2. Jim–Za (ج–ز)  3. 'Ain–Hamzah (ع–ء)
/// 4. Ha (ح–هـ)       5. Dhad–Dal (ض–د) 6. Tha–Ta (ط–ت)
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

  /// Pasangan Mutajanisain (Titik kontak makhraj sama persis, beda sifat/tebal-tipis) -> C_sejenis (0.40)
  /// Mencakup pasangan kritis MAN 1: Tha–Ta (ط–ت)
  static const List<Set<String>> mutajanisainGroups = [
    {'ط', 'د', 'ت'},
    {'ظ', 'ذ', 'ث'},
    {'ص', 'ز', 'س'},
    {'غ', 'خ'},
    {'ع', 'ح'},
    {'ء', 'ه'},
    {'ب', 'م', 'و'},
  ];

  /// Pasangan Mutaqaribain (Satu organ besar, titik makhraj bergeser/berdekatan) -> C_dekat (0.60)
  /// Mencakup pasangan kritis MAN 1: Syin–Sin (ش–س), Jim–Za (ج–ز), 'Ain–Hamzah (ع–ء),
  /// Ha (ح–هـ), dan Dhad–Dal (ض–د).
  static const List<Set<String>> mutaqaribainGroups = [
    {'ق', 'ك'},
    {'ل', 'ن', 'ر'},
    {'ج', 'ش', 'ي'},
    {'ج', 'ز'}, // Pasangan kritis MAN 1: Jim–Za
    {'س', 'ش'}, // Pasangan kritis MAN 1: Syin–Sin
    {'ع', 'ء'}, // Pasangan kritis MAN 1: 'Ain–Hamzah
    {'ح', 'ه'}, // Pasangan kritis MAN 1: Ha besar–Ha kecil
    {'ض', 'د'}, // Pasangan kritis MAN 1: Dhad–Dal
    {'ض', 'ط'},
    {'ض', 'ظ'},
    {'ث', 'س'},
    {'ذ', 'ز'},
  ];

  /// Klasifikasi relasi fonetik antara karakter referensi [ref] dan hipotesis [hyp].
  static PhoneticRelation classifyRelation(String ref, String hyp) {
    if (ref == hyp) return PhoneticRelation.identical;

    // 1. Cek Mutajanisain (1 makhraj sama persis, beda sifat)
    for (final group in mutajanisainGroups) {
      if (group.contains(ref) && group.contains(hyp)) {
        return PhoneticRelation.mutajanisain;
      }
    }

    // 2. Cek Mutaqaribain (makhraj berdekatan / bergeser titik)
    for (final group in mutaqaribainGroups) {
      if (group.contains(ref) && group.contains(hyp)) {
        return PhoneticRelation.mutaqaribain;
      }
    }

    // 3. Cek Mad & Ghunnah
    if (jaufMad.contains(ref) && jaufMad.contains(hyp)) {
      return PhoneticRelation.tajweedMad;
    }
    if (khaisyumGhunnah.contains(ref) && khaisyumGhunnah.contains(hyp)) {
      return PhoneticRelation.tajweedGhunnah;
    }

    // 4. Beda daerah artikulasi jauh -> Mutaba'idain (Lahn Jali fatal)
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
