import 'package:flutter_test/flutter_test.dart';
import 'package:sobat_ngaji/features/local_asr/data/local_phoneme_map.dart';

void main() {
  group('LocalPhonemeMap', () {
    final map = LocalPhonemeMap({
      'بِسْمِ اللَّهِ الرَّحْمَنِ الرَّحِيمِ': 'بِسمِ للَااهِ ررَحمَاانِ ررَحِۦۦم',
      'وَالضُّحَى': 'وَضضُحَاا',
      'قُلْ هُوَ اللَّهُ أَحَدٌ': 'قُل هُوَ للَااهُ ءَحَدڇ',
      'قُلْ أَعُوذُ بِرَبِّ النَّاسِ': 'قُل ءَعُۥۥذُ بِرَببِ ننننَااس',
      'مَلِكِ النَّاسِ': 'مَلِكِ ننننَااس',
    });

    test('matches exact keys', () {
      expect(
        map.targetFor('بِسْمِ اللَّهِ الرَّحْمَنِ الرَّحِيمِ'),
        'بِسمِ للَااهِ ررَحمَاانِ ررَحِۦۦم',
      );
    });

    test('matches keys with dagger alif and alternate harakat', () {
      // In practice item: 'بِسْمِ اللّٰهِ الرَّحْمٰنِ الرَّحِيْمِ'
      expect(
        map.targetFor('بِسْمِ اللّٰهِ الرَّحْمٰنِ الرَّحِيْمِ'),
        'بِسمِ للَااهِ ررَحمَاانِ ررَحِۦۦم',
      );
    });

    test('matches Ad-Duha with dagger alif and tanween variations', () {
      expect(map.targetFor('وَالضُّحَىٰ'), 'وَضضُحَاا');
      expect(map.targetFor('قُلْ هُوَ اللّٰهُ أَحَدٌ'), 'قُل هُوَ للَااهُ ءَحَدڇ');
    });

    test('composes multi-verse combined practices via greedy segmentation', () {
      expect(
        map.targetFor('قُلْ أَعُوذُ بِرَبِّ النَّاسِ مَلِكِ النَّاسِ'),
        'قُل ءَعُۥۥذُ بِرَببِ ننننَااس مَلِكِ ننننَااس',
      );
    });
  });
}
