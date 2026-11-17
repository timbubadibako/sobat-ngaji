import 'package:flutter_test/flutter_test.dart';
import 'package:sobat_ngaji/features/local_asr/data/local_evaluation_service.dart';
import 'package:sobat_ngaji/features/local_asr/domain/entities/weighted_levenshtein_config.dart';

void main() {
  group('Adaptive Weighted Levenshtein Distance Unit Tests', () {
    late LocalEvaluationService evaluator;

    setUp(() {
      evaluator = LocalEvaluationService();
    });

    test('1. Pelafalan identik sempurna menghasilkan distance 0.0 & similarity 100%', () {
      final result = evaluator.evaluateWeighted(
        'بِسْمِ',
        'بِسْمِ',
        level: RecitationLevel.intermediate,
      );

      expect(result['weighted_distance'], 0.0);
      expect(result['similarity'], 100.0);
      expect(result['passed'], isTrue);
      expect(result['status'], 'passed');
    });

    test('2. Mutajanisain (ت vs ط): Ditoleransi di Pemula, tapi Dihukum di Mahir', () {
      // Kata target 'طَ' terbaca 'تَ' (sama-sama ujung lidah gigi seri atas, beda sifat tebal/tipis)
      final beginnerResult = evaluator.evaluateWeighted(
        'طَ',
        'تَ',
        level: RecitationLevel.beginner,
      );

      final advancedResult = evaluator.evaluateWeighted(
        'طَ',
        'تَ',
        level: RecitationLevel.advanced,
      );

      // Pada Pemula: biaya mutajanisain hanya 0.10 (Similarity 95% -> Lulus)
      expect(beginnerResult['similarity'], greaterThanOrEqualTo(85.0));
      expect(beginnerResult['passed'], isTrue);

      // Pada Mahir: biaya mutajanisain 0.70 (Similarity 65% -> Gagal/Makhraj Error)
      expect(advancedResult['similarity'], lessThan(75.0));
      expect(advancedResult['passed'], isFalse);
    });

    test('3. Mutaqaribain (ق vs ك): Pangkal lidah dalam vs luar bergradasi proporsional', () {
      // Kata 'قُلْ' terbaca 'كُلْ'
      final intermediateResult = evaluator.evaluateWeighted(
        'قُلْ',
        'كُلْ',
        level: RecitationLevel.intermediate,
      );

      // Biaya mutaqaribain 0.60, kata tetap terdeteksi selaras tanpa nilai 0%
      expect(intermediateResult['similarity'], inInclusiveRange(70.0, 85.0));
    });

    test('4. Mutabaidain (ح vs م): Lintas organ total (Tenggorokan vs Bibir) dihukum penuh 1.0', () {
      final result = evaluator.evaluateWeighted(
        'حَ',
        'مَ',
        level: RecitationLevel.intermediate,
      );

      // Huruf pertama tertukar total lintas organ
      expect(result['passed'], isFalse);
      expect(result['status'], 'makhrajError');
    });

    test('5. Delesi Mad Thabi\'i bergradasi: ringan di Pemula, ketat di Mahir', () {
      // Kata 'قَا' (2 harakat) terbaca 'قَ' (1 harakat)
      final beginner = evaluator.evaluateWeighted(
        'قَا',
        'قَ',
        level: RecitationLevel.beginner,
      );

      final advanced = evaluator.evaluateWeighted(
        'قَا',
        'قَ',
        level: RecitationLevel.advanced,
      );

      // Pemula mendapat penalti mad ringan (madDelCost = 0.20)
      expect(beginner['similarity'], greaterThan(85.0));

      // Mahir mendapat penalti tegas (madDelCost = 0.80)
      expect(advanced['similarity'], lessThan(80.0));
    });

    test('6. Insersi desah nafas mic (ه atau spasi) tidak menjatuhkan nilai santri secara fatal', () {
      // Santri membaca 'بِسْمِ' tapi ada desah mic hembusan 'ه' di akhir: 'بِسْمِه'
      final result = evaluator.evaluateWeighted(
        'بِسْمِ',
        'بِسْمِه',
        level: RecitationLevel.intermediate,
      );

      // Penalti noise hanya 0.30, santri tetap lulus passed/kuning bukan merah
      expect(result['similarity'], greaterThanOrEqualTo(80.0));
    });
  });
}
