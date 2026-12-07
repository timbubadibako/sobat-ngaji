import 'package:flutter_test/flutter_test.dart';
import 'package:sobat_ngaji/features/evaluation/data/services/evaluation_service.dart';
import 'package:sobat_ngaji/features/evaluation/domain/entities/evaluation_result.dart';

void main() {
  test('MockEvaluationService returns final evaluation contract with scientific calculation', () async {
    const service = MockEvaluationService();

    final result = await service.evaluate('ad_dhuha_1');

    expect(result.matchScore, greaterThan(0));
    expect(result.matchScore, lessThanOrEqualTo(100));
    expect(result.confidenceLevel, anyOf('High', 'Medium', 'Low'));
    expect(result.highlights.first.status, HighlightStatus.read);
    expect(result.highlights.first.expectedPhonemes, isNotEmpty);
    expect(result.highlights.first.detectedPhonemes, isNotEmpty);
    expect(result.per, greaterThanOrEqualTo(0.0));
    expect(result.editDistance, greaterThanOrEqualTo(0));
    expect(result.latencyMs, greaterThan(0));
    expect(result.events, contains('evaluation.completed'));
  });

  test('maps backend evaluation payload into informative result', () {
    final result = evaluationResultFromJson({
      'resultId': 'result_1',
      'practiceItemId': 'item_1',
      'matchScore': 91.6,
      'confidenceLevel': 'high',
      'summary': 'Bacaan stabil.',
      'recommendation': 'Pertahankan tempo.',
      'per': 0.08,
      'edit_distance': 1,
      'latency_ms': 130,
      'highlights': [
        {
          'segment': 'الضُّحَىٰ',
          'status': 'needs_check',
          'note': 'Periksa pelafalan ض.',
          'expected_phonemes': 'd - aa - d',
          'detected_phonemes': 'z - aa - l',
        },
      ],
      'letterInsights': [
        {'letter': 'ض', 'masteryScore': 72.4, 'mistakeCount': 1},
      ],
    });

    expect(result.matchScore, 92);
    expect(result.per, 0.08);
    expect(result.editDistance, 1);
    expect(result.latencyMs, 130);
    expect(result.highlights.single.status, HighlightStatus.needsCheck);
    expect(result.highlights.single.expectedPhonemes, 'd - aa - d');
    expect(result.highlights.single.detectedPhonemes, 'z - aa - l');
    expect(result.letterInsights.single.masteryScore, 72);
  });
}
