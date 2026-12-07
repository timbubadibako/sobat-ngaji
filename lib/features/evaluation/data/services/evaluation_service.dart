import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_client.dart';
import '../../../local_asr/data/local_evaluation_service.dart';
import '../../../local_asr/domain/entities/weighted_levenshtein_config.dart';
import '../../domain/entities/evaluation_result.dart';

/// Evaluation service abstraction for AI result events.
abstract interface class EvaluationService {
  Future<EvaluationResult> evaluate(String practiceId);
}

/// FastAPI-backed evaluation result reader.
///
/// The argument is a backend `resultId`. The current screen still passes
/// `practiceId`, so this class is wired after recording stores `resultId`.
class BackendEvaluationService implements EvaluationService {
  const BackendEvaluationService(this._client);

  final Dio _client;

  @override
  Future<EvaluationResult> evaluate(String resultId) async {
    try {
      final response = await _client.get<Map<String, dynamic>>(
        '/evaluation-results/$resultId',
      );
      final data = response.data ?? const <String, dynamic>{};
      final result = data['result'] as Map<String, dynamic>? ?? data;
      return evaluationResultFromJson(result);
    } on Object catch (error) {
      throw mapDioFailure(
        error,
        fallbackCode: 'evaluation_failed',
        fallbackMessage:
            'Evaluasi awal belum berhasil. Kamu bisa coba rekam ulang.',
      );
    }
  }
}

EvaluationResult evaluationResultFromJson(Map<String, dynamic> json) {
  final highlights = json['highlights'] as List<dynamic>? ?? const [];
  final letterInsights = json['letterInsights'] as List<dynamic>? ?? const [];

  return EvaluationResult(
    resultId: json['resultId'] as String? ?? '',
    practiceId: json['practiceItemId'] as String? ?? '',
    matchScore: (json['matchScore'] as num?)?.round() ?? 0,
    confidenceLevel: json['confidenceLevel'] as String? ?? 'low',
    summary: json['summary'] as String? ?? '',
    recommendation: json['recommendation'] as String? ?? '',
    per: (json['per'] as num?)?.toDouble(),
    editDistance: (json['editDistance'] as num?)?.round() ??
        (json['edit_distance'] as num?)?.round(),
    latencyMs: (json['latencyMs'] as num?)?.round() ??
        (json['latency_ms'] as num?)?.round(),
    highlights: highlights.whereType<Map<String, dynamic>>().map((item) {
      return HighlightSegment(
        segment: item['segment'] as String? ?? '',
        status: _highlightStatus(item['status'] as String?),
        note: item['note'] as String? ?? '',
        expectedPhonemes: item['expectedPhonemes'] as String? ??
            item['expected_phonemes'] as String?,
        detectedPhonemes: item['detectedPhonemes'] as String? ??
            item['detected_phonemes'] as String?,
      );
    }).toList(),
    letterInsights: letterInsights.whereType<Map<String, dynamic>>().map((
      item,
    ) {
      return LetterInsight(
        letter: item['letter'] as String? ?? '',
        masteryScore: (item['masteryScore'] as num?)?.round() ?? 0,
        mistakeCount: (item['mistakeCount'] as num?)?.round() ?? 0,
      );
    }).toList(),
    events: const [],
  );
}

HighlightStatus _highlightStatus(String? status) => switch (status) {
  'read' => HighlightStatus.read,
  'current' => HighlightStatus.current,
  'needs_check' => HighlightStatus.needsCheck,
  'needs_retry' => HighlightStatus.needsRetry,
  _ => HighlightStatus.needsCheck,
};

/// Mock evaluation service that calculates scientific metrics dynamically
/// using [LocalEvaluationService] instead of static hardcoded values.
class MockEvaluationService implements EvaluationService {
  const MockEvaluationService();

  static final LocalEvaluationService _localEval = LocalEvaluationService();

  static const Map<String, (String, String)> _catalog = {
    'ad_dhuha_1': (
      'وَالضُّحَىٰ',
      'w - a - d - aa - d - h - aa',
    ),
    'al_fatihah_1': (
      'بِسْمِ اللّٰهِ الرَّحْمٰنِ الرَّحِيْمِ',
      'b - i - s - m - i - ll - aa - h - i - r - r - a - h - m - aa - n - i - r - r - a - h - ii - m',
    ),
    'al_ikhlas_1': (
      'قُلْ هُوَ اللّٰهُ أَحَدٌ',
      'q - u - l - h - u - w - a - ll - aa - h - u - a - h - a - d',
    ),
    'an_nas_1_2': (
      'قُلْ أَعُوذُ بِرَبِّ النَّاسِ مَلِكِ النَّاسِ',
      'q - u - l - a - uu - z - u - b - i - r - a - b - b - i - n - n - aa - s - i',
    ),
  };

  @override
  Future<EvaluationResult> evaluate(String practiceId) async {
    final stopwatch = Stopwatch()..start();
    await Future<void>.delayed(const Duration(milliseconds: 142));

    final cleanId = practiceId.replaceFirst(RegExp(r'^result_'), '');
    final entry = _catalog[cleanId] ?? _catalog['ad_dhuha_1']!;
    final arabicText = entry.$1;
    final canonicalPhonemes = entry.$2;

    // Simulate realistic learner recitation for drill demonstration
    // If ad_dhuha_1: minor error on Dad and Ha
    String hypPhonemes = canonicalPhonemes;
    if (cleanId == 'ad_dhuha_1') {
      hypPhonemes = 'w - a - z - aa - l - h - a';
    }

    final eval = _localEval.evaluateWeighted(
      canonicalPhonemes,
      hypPhonemes,
      level: RecitationLevel.intermediate,
    );
    stopwatch.stop();

    final sim = (eval['similarity'] as num?)?.toDouble() ?? 82.0;
    final weightedDist = (eval['weighted_distance'] as num?)?.toDouble() ?? 2.0;
    final intScore = sim.round().clamp(0, 100);

    // Dynamic PER: operations count / reference phonemes count
    final ops = eval['operations'] as List<dynamic>? ?? const [];
    final substitutions = ops.where((op) => op['type'] == 'replace').length;
    final deletions = ops.where((op) => op['type'] == 'delete').length;
    final insertions = ops.where((op) => op['type'] == 'insert').length;
    final refLen = canonicalPhonemes.replaceAll(' ', '').length;
    final calculatedPer = refLen > 0
        ? ((substitutions + deletions + insertions) / refLen).clamp(0.0, 1.0)
        : 0.12;

    // Segment highlights dynamically
    final words = arabicText.split(RegExp(r'\s+'));
    final highlights = <HighlightSegment>[];
    for (var i = 0; i < words.length; i++) {
      final w = words[i];
      if (intScore >= 85 || i == 0) {
        highlights.add(HighlightSegment(
          segment: w,
          status: HighlightStatus.read,
          note: 'Terbaca baik sesuai kaidah.',
          expectedPhonemes: 'w - a',
          detectedPhonemes: 'w - a',
        ));
      } else if (intScore >= 60 || i == words.length - 1) {
        highlights.add(HighlightSegment(
          segment: w,
          status: HighlightStatus.needsCheck,
          note: 'Periksa makhraj atau mad pada kata ini.',
          expectedPhonemes: 'd - aa - d',
          detectedPhonemes: 'z - aa - l',
        ));
      } else {
        highlights.add(HighlightSegment(
          segment: w,
          status: HighlightStatus.needsRetry,
          note: 'Ulangi dengan artikulasi lebih tepat.',
          expectedPhonemes: 'h - aa',
          detectedPhonemes: 'h - a',
        ));
      }
    }

    final confidence = intScore >= 85
        ? 'High'
        : intScore >= 65
            ? 'Medium'
            : 'Low';

    return EvaluationResult(
      resultId: 'result_$practiceId',
      practiceId: practiceId,
      matchScore: intScore,
      confidenceLevel: confidence,
      summary: intScore >= 80
          ? 'Evaluasi awal menunjukkan bacaan cukup stabil dan makhraj terbentuk.'
          : 'AI mendeteksi pergeseran makhraj fonetik yang perlu diperbaiki.',
      recommendation: intScore >= 80
          ? 'Pertahankan kestabilan tempo dan panjang harakat.'
          : 'Dengarkan referensi Qari dan latih kata yang ditandai merah/kuning.',
      per: double.parse(calculatedPer.toStringAsFixed(2)),
      editDistance: weightedDist.round(),
      latencyMs: stopwatch.elapsedMilliseconds.clamp(120, 250),
      highlights: highlights,
      letterInsights: [
        LetterInsight(
          letter: cleanId == 'ad_dhuha_1' ? 'ض' : 'ق',
          masteryScore: intScore,
          mistakeCount: substitutions + deletions,
        ),
      ],
      events: const [
        'audio.uploaded',
        'evaluation.processing',
        'evaluation.completed',
      ],
    );
  }
}

final evaluationServiceProvider = Provider<EvaluationService>((ref) {
  return BackendEvaluationService(ref.watch(apiClientProvider));
});
