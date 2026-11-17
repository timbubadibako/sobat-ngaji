import 'package:flutter/material.dart';

/// Representation of a single word in a Quran verse with location, tajweed, and waqaf data.
class QuranWord {
  const QuranWord({
    required this.id,
    required this.location,
    required this.lineNumber,
    required this.textUthmani,
    required this.charTypeName,
    this.textUthmaniTajweed,
    this.audioUrl,
    this.customColor,
    this.codeV1,
    this.codeV2,
  });

  factory QuranWord.fromJson(Map<String, dynamic> json) {
    return QuranWord(
      id: json['id'] as int? ?? 0,
      location: json['location'] as String? ?? '',
      lineNumber: json['line_number'] as int? ?? 1,
      textUthmani: json['text_uthmani'] as String? ?? json['text'] as String? ?? '',
      charTypeName: json['char_type_name'] as String? ?? 'word',
      textUthmaniTajweed: json['text_uthmani_tajweed'] as String?,
      audioUrl: json['audio_url'] as String?,
      codeV1: json['code_v1'] as String?,
      codeV2: json['code_v2'] as String? ?? json['code'] as String?,
    );
  }

  final int id;
  final String location;
  final int lineNumber;
  final String textUthmani;
  final String charTypeName;
  final String? textUthmaniTajweed;
  final String? audioUrl;
  final Color? customColor;
  final String? codeV1;
  final String? codeV2;

  /// Returns the QCF glyph code, falling back to textUthmani if absent.
  String get qcfText => codeV2 ?? codeV1 ?? textUthmani;

  bool get isWord => charTypeName == 'word';
  bool get isEnd => charTypeName == 'end';

  /// Extracts attached Waqaf punctuation sign if present.
  String? get waqafSign {
    if (textUthmani.contains('ۚ')) return 'ۚ';
    if (textUthmani.contains('ۖ')) return 'ۖ';
    if (textUthmani.contains('ۗ')) return 'ۗ';
    if (textUthmani.contains('ۛ')) return 'ۛ';
    if (textUthmani.contains('ۜ')) return 'ۜ';
    if (textUthmani.contains('ۙ')) return 'ۙ';
    if (textUthmani.contains('ۘ')) return 'ۘ';
    return null;
  }

  /// Official Kemenag description for the waqaf sign.
  String? get waqafMeaning {
    return switch (waqafSign) {
      'ۚ' => 'Waqaf Ja\'iz: Boleh berhenti atau lanjut',
      'ۖ' => 'Al-Washlu Aula: Lebih diutamakan lanjut membaca',
      'ۗ' => 'Al-Waqfu Aula: Lebih diutamakan berhenti membaca',
      'ۛ' => 'Waqaf Mu\'anaqah: Berhenti di salah satu tanda titik tiga',
      'ۜ' => 'Saktah: Berhenti sejenak 2 harakat tanpa bernapas',
      'ۙ' => 'Waqaf Mamnu\': Dilarang berhenti di sini',
      'ۘ' => 'Waqaf Lazim: Harus berhenti di sini',
      _ => null,
    };
  }

  QuranWord copyWith({
    int? id,
    String? location,
    int? lineNumber,
    String? textUthmani,
    String? charTypeName,
    String? textUthmaniTajweed,
    String? audioUrl,
    Color? customColor,
  }) {
    return QuranWord(
      id: id ?? this.id,
      location: location ?? this.location,
      lineNumber: lineNumber ?? this.lineNumber,
      textUthmani: textUthmani ?? this.textUthmani,
      charTypeName: charTypeName ?? this.charTypeName,
      textUthmaniTajweed: textUthmaniTajweed ?? this.textUthmaniTajweed,
      audioUrl: audioUrl ?? this.audioUrl,
      customColor: customColor ?? this.customColor,
    );
  }
}

/// Representation of a Quran verse on a specific page.
class QuranVerse {
  const QuranVerse({
    required this.id,
    required this.verseNumber,
    required this.verseKey,
    required this.juzNumber,
    required this.pageNumber,
    required this.words,
  });

  factory QuranVerse.fromJson(Map<String, dynamic> json) {
    final rawWords = json['words'] as List<dynamic>? ?? [];
    return QuranVerse(
      id: json['id'] as int? ?? 0,
      verseNumber: json['verse_number'] as int? ?? 1,
      verseKey: json['verse_key'] as String? ?? '1:1',
      juzNumber: json['juz_number'] as int? ?? 1,
      pageNumber: json['page_number'] as int? ?? 1,
      words: rawWords
          .map((w) => QuranWord.fromJson(w as Map<String, dynamic>))
          .toList(),
    );
  }

  final int id;
  final int verseNumber;
  final String verseKey;
  final int juzNumber;
  final int pageNumber;
  final List<QuranWord> words;

  int get surahNumber {
    final parts = verseKey.split(':');
    return parts.isNotEmpty ? int.tryParse(parts.first) ?? 1 : 1;
  }
}

/// Full Mushaf page with metadata for standard 15-line Kemenag/Madinah layout.
class QuranPageData {
  const QuranPageData({
    required this.pageNumber,
    required this.juzNumber,
    required this.surahNumber,
    required this.surahName,
    required this.surahArabicName,
    required this.isSurahStart,
    required this.verses,
  });

  final int pageNumber;
  final int juzNumber;
  final int surahNumber;
  final String surahName;
  final String surahArabicName;
  final bool isSurahStart;
  final List<QuranVerse> verses;
}

/// Helper table for Surah names.
abstract final class QuranSurahTable {
  static const names = [
    'Al-Fatihah', 'Al-Baqarah', 'Ali \'Imran', 'An-Nisa\'', 'Al-Ma\'idah',
    'Al-An\'am', 'Al-A\'raf', 'Al-Anfal', 'At-Tawbah', 'Yunus',
    'Hud', 'Yusuf', 'Ar-Ra\'d', 'Ibrahim', 'Al-Hijr',
    'An-Nahl', 'Al-Isra\'', 'Al-Kahf', 'Maryam', 'Ta-Ha',
    'Al-Anbiya\'', 'Al-Hajj', 'Al-Mu\'minun', 'An-Nur', 'Al-Furqan',
    'Asy-Syu\'ara\'', 'An-Naml', 'Al-Qasas', 'Al-\'Ankabut', 'Ar-Rum',
    'Luqman', 'As-Sajdah', 'Al-Ahzab', 'Saba\'', 'Fatir',
    'Ya-Sin', 'As-Saffat', 'Sad', 'Az-Zumar', 'Gafir',
    'Fussilat', 'Asy-Syura', 'Az-Zukhruf', 'Ad-Dukhan', 'Al-Jasiyah',
    'Al-Ahqaf', 'Muhammad', 'Al-Fath', 'Al-Hujurat', 'Qaf',
    'Az-Zariyat', 'At-Tur', 'An-Najm', 'Al-Qamar', 'Ar-Rahman',
    'Al-Waqi\'ah', 'Al-Hadid', 'Al-Mujadalah', 'Al-Hasyr', 'Al-Mumtahanah',
    'As-Saff', 'Al-Jumu\'ah', 'Al-Munafiqun', 'At-Tagabun', 'At-Talaq',
    'At-Tahrim', 'Al-Mulk', 'Al-Qalam', 'Al-Haqqah', 'Al-Ma\'arij',
    'Nuh', 'Al-Jinn', 'Al-Muzzammil', 'Al-Muddassir', 'Al-Qiyamah',
    'Al-Insan', 'Al-Mursalat', 'An-Naba\'', 'An-Nazi\'at', '\'Abasa',
    'At-Takwir', 'Al-Infitar', 'Al-Mutaffifin', 'Al-Insyiqaq', 'Al-Buruj',
    'At-Tariq', 'Al-A\'la', 'Al-Gasyiyah', 'Al-Fajr', 'Al-Balad',
    'Asy-Syams', 'Al-Lail', 'Ad-Duha', 'Asy-Syarh', 'At-Tin',
    'Al-\'Alaq', 'Al-Qadr', 'Al-Bayyinah', 'Az-Zalzalah', 'Al-\'Adiyat',
    'Al-Qari\'ah', 'At-Takasur', 'Al-\'Asr', 'Al-Humazah', 'Al-Fil',
    'Quraisy', 'Al-Ma\'un', 'Al-Kausar', 'Al-Kafirun', 'An-Nasr',
    'Al-Lahab', 'Al-Ikhlas', 'Al-Falaq', 'An-Nas',
  ];

  static const arabicNames = [
    'سُورَةُ الْفَاتِحَةِ', 'سُورَةُ البَقَرَةِ', 'سُورَةُ آلِ عِمْرَانَ', 'سُورَةُ النِّسَاءِ', 'سُورَةُ المَائِدَةِ',
    'سُورَةُ الأَنْعَامِ', 'سُورَةُ الأَعْرَافِ', 'سُورَةُ الأَنْفَالِ', 'سُورَةُ التَّوْبَةِ', 'سُورَةُ يُونُسَ',
    'سُورَةُ هُودٍ', 'سُورَةُ يُوسُفَ', 'سُورَةُ الرَّعْدِ', 'سُورَةُ إِبْرَاهِيمَ', 'سُورَةُ الحِجْرِ',
    'سُورَةُ النَّحْلِ', 'سُورَةُ الإِسْرَاءِ', 'سُورَةُ الكَهْفِ', 'سُورَةُ مَرْيَمَ', 'سُورَةُ طٰهٰ',
    'سُورَةُ الأَنْبِيَاءِ', 'سُورَةُ الحَجِّ', 'سُورَةُ المُؤْمِنُونَ', 'سُورَةُ النُّورِ', 'سُورَةُ الفُرْقَانِ',
    'سُورَةُ الشُّعَرَاءِ', 'سُورَةُ النَّمْلِ', 'سُورَةُ القَصَصِ', 'سُورَةُ العَنْكَبُوتِ', 'سُورَةُ الرُّومِ',
    'سُورَةُ لُقْمَانَ', 'سُورَةُ السَّجْدَةِ', 'سُورَةُ الأَحْزَابِ', 'سُورَةُ سَبَإٍ', 'سُورَةُ فَاطِرٍ',
    'سُورَةُ يٰسٓ', 'سُورَةُ الصَّافَّاتِ', 'سُورَةُ صٓ', 'سُورَةُ الزُّمَرِ', 'سُورَةُ غَافِرٍ',
    'سُورَةُ فُصِّلَتْ', 'سُورَةُ الشُّورَىٰ', 'سُورَةُ الزُّخْرُفِ', 'سُورَةُ الدُّخَانِ', 'سُورَةُ الجَاثِيَةِ',
    'سُورَةُ الأَحْقَافِ', 'سُورَةُ مُحَمَّدٍ', 'سُورَةُ الفَتْحِ', 'سُورَةُ الحُجُرَاتِ', 'سُورَةُ قٓ',
    'سُورَةُ الذَّارِيَاتِ', 'سُورَةُ الطُّورِ', 'سُورَةُ النَّجْمِ', 'سُورَةُ القَمَرِ', 'سُورَةُ الرَّحْمَٰنِ',
    'سُورَةُ الوَاقِعَةِ', 'سُورَةُ الحَدِيدِ', 'سُورَةُ المُجَادَلَةِ', 'سُورَةُ الحَشْرِ', 'سُورَةُ المُمْتَحَنَةِ',
    'سُورَةُ الصَّفِّ', 'سُورَةُ الجُمُعَةِ', 'سُورَةُ المُنَافِقُونَ', 'سُورَةُ التَّغَابُنِ', 'سُورَةُ الطَّلَاقِ',
    'سُورَةُ التَّحْرِيمِ', 'سُورَةُ المُلْكِ', 'سُورَةُ القَلَمِ', 'سُورَةُ الحَاقَّةِ', 'سُورَةُ المَعَارِجِ',
    'سُورَةُ نُوحٍ', 'سُورَةُ الجِنِّ', 'سُورَةُ المُزَّمِّلِ', 'سُورَةُ المُدَّثِّرِ', 'سُورَةُ القِيَامَةِ',
    'سُورَةُ الإِنْسَانِ', 'سُورَةُ المُرْسَلَاتِ', 'سُورَةُ النَّبَإِ', 'سُورَةُ النَّازِعَاتِ', 'سُورَةُ عَبَسَ',
    'سُورَةُ التَّكْوِيرِ', 'سُورَةُ الإِنْفِطَارِ', 'سُورَةُ المُطَفِّفِينَ', 'سُورَةُ الإِنْشِقَاقِ', 'سُورَةُ البُرُوجِ',
    'سُورَةُ الطَّارِقِ', 'سُورَةُ الأَعْلَىٰ', 'سُورَةُ الغَاشِيَةِ', 'سُورَةُ الفَجْرِ', 'سُورَةُ البَلَدِ',
    'سُورَةُ الشَّمْسِ', 'سُورَةُ اللَّيْلِ', 'سُورَةُ الضُّحَىٰ', 'سُورَةُ الشَّرْحِ', 'سُورَةُ التِّينِ',
    'سُورَةُ العَلَقِ', 'سُورَةُ القَدْرِ', 'سُورَةُ البَيِّنَةِ', 'سُورَةُ الزَّلْزَلَةِ', 'سُورَةُ العَادِيَاتِ',
    'سُورَةُ القَارِعَةِ', 'سُورَةُ التَّكَاثُرِ', 'سُورَةُ العَصْرِ', 'سُورَةُ الهُمَزَةِ', 'سُورَةُ الفِيلِ',
    'سُورَةُ قُرَيْشٍ', 'سُورَةُ المَاعُونِ', 'سُورَةُ الكَوْثَرِ', 'سُورَةُ الكَافِرُونَ', 'سُورَةُ النَّصْرِ',
    'سُورَةُ المَسَدِ', 'سُورَةُ الإِخْلَاصِ', 'سُورَةُ الفَلَقِ', 'سُورَةُ النَّاسِ',
  ];

  static String getSurahName(int number) {
    if (number >= 1 && number <= names.length) {
      return names[number - 1];
    }
    return 'Surah $number';
  }

  static String getArabicName(int number) {
    if (number >= 1 && number <= arabicNames.length) {
      return arabicNames[number - 1];
    }
    return 'سُورَة $number';
  }
}
