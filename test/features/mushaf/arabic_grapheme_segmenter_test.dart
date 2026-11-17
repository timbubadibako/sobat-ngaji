import 'package:flutter_test/flutter_test.dart';
import 'package:sobat_ngaji/features/mushaf/domain/services/arabic_grapheme_segmenter.dart';

void main() {
  group('ArabicGraphemeSegmenter', () {
    test('splits word into correct base character and diacritic clusters', () {
      // Kata: رِّزْقًا (Ra dengan kasrah dan tasydid, Zay dengan sukun, Qaf dengan fathah, Alif dengan tanwin)
      const word = 'رِّزْقًا';
      final clusters = splitWordIntoLetterClusters(word);

      expect(clusters.isNotEmpty, isTrue);
      // Setiap cluster harus merekonstruksi kata aslinya jika digabungkan
      final reconstructed = clusters.map((c) => c.text).join();
      expect(reconstructed, equals(word));

      // Cluster pertama harus huruf Ra dengan tasydid dan kasrah
      expect(clusters.first.text, equals('رِّ'));
    });

    test('preserves ligatures and waqaf marks within cluster', () {
      const wordWithWaqaf = 'الْأَنْهَارُ ۖ';
      final clusters = splitWordIntoLetterClusters(wordWithWaqaf);
      final reconstructed = clusters.map((c) => c.text).join();
      expect(reconstructed, equals(wordWithWaqaf));
    });
  });
}
