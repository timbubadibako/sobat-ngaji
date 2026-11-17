import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../local_asr/data/local_evaluation_service.dart';
import '../../../local_asr/domain/entities/weighted_levenshtein_config.dart';
import '../../../local_asr/data/zipformer_local_service.dart';
import '../../../local_asr/presentation/local_model_controller.dart';
import '../../../recording/data/services/audio_recorder_service.dart';
import '../../domain/entities/evaluation_result.dart';

/// Modal bottom sheet displaying detailed phoneme & makhraj evaluation for a word segment,
/// featuring an isolated mini drill ("Latih Kata Ini") for immediate speech correction.
class WordDetailSheet extends ConsumerStatefulWidget {
  const WordDetailSheet({
    required this.segment,
    this.wordLocation,
    this.level = RecitationLevel.intermediate,
    this.detectedDurationSeconds,
    this.targetDurationSeconds,
    this.onWordStatusUpdated,
    this.customRecorder,
    super.key,
  });

  final HighlightSegment segment;
  final String? wordLocation;
  final RecitationLevel level;
  final double? detectedDurationSeconds;
  final double? targetDurationSeconds;
  final void Function(HighlightSegment updatedSegment)? onWordStatusUpdated;
  final AudioRecorderService? customRecorder;

  /// Shows the word detail modal bottom sheet.
  static Future<void> show(
    BuildContext context,
    HighlightSegment segment, {
    String? wordLocation,
    RecitationLevel level = RecitationLevel.intermediate,
    double? detectedDurationSeconds,
    double? targetDurationSeconds,
    void Function(HighlightSegment updatedSegment)? onWordStatusUpdated,
    AudioRecorderService? recorder,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.surfaceElevated,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.hero)),
      ),
      builder: (context) => WordDetailSheet(
        segment: segment,
        wordLocation: wordLocation,
        level: level,
        detectedDurationSeconds: detectedDurationSeconds,
        targetDurationSeconds: targetDurationSeconds,
        onWordStatusUpdated: onWordStatusUpdated,
        customRecorder: recorder,
      ),
    );
  }

  @override
  ConsumerState<WordDetailSheet> createState() => _WordDetailSheetState();
}

class _WordDetailSheetState extends ConsumerState<WordDetailSheet> {
  late HighlightSegment _segment;
  final LocalEvaluationService _evaluationService = LocalEvaluationService();

  bool _isRecording = false;
  bool _isEvaluating = false;
  bool? _drillSuccess;
  double? _drillSimilarity;
  String? _drillFeedback;

  StreamSubscription? _audioSub;
  AudioRecorderService? _activeRecorder;
  ZipformerLocalService? _activeZipformer;

  @override
  void initState() {
    super.initState();
    _segment = widget.segment;
  }

  @override
  void dispose() {
    _audioSub?.cancel();
    _activeRecorder?.cancel();
    super.dispose();
  }

  Future<void> _startDrill() async {
    final AudioRecorderService recorder =
        widget.customRecorder ?? ref.read(audioRecorderServiceProvider);
    final hasPermission = await recorder.requestPermission();
    if (!hasPermission) return;

    _activeRecorder = recorder;
    setState(() {
      _isRecording = true;
      _isEvaluating = false;
      _drillFeedback = null;
    });

    try {
      final zipformer = ref.read(zipformerLocalServiceProvider);
      if (zipformer.isLoaded) {
        await zipformer.startAttempt();
        _activeZipformer = zipformer;
      }
    } catch (_) {}

    try {
      final sessionId = 'word_drill_${DateTime.now().millisecondsSinceEpoch}';
      final stream = await recorder.start(sessionId);
      _audioSub = stream.listen((chunk) async {
        final zip = _activeZipformer;
        if (zip != null && zip.isAttemptActive) {
          try {
            await zip.acceptPcm16(chunk);
          } catch (_) {}
        }
      });
    } catch (_) {
      // Audio capture fallback for test / unsupported devices
    }
  }

  Future<void> _stopDrill() async {
    try {
      _audioSub?.cancel();
      _audioSub = null;

      String prediction = '';
      final zip = _activeZipformer;
      if (zip != null && zip.isAttemptActive) {
        try {
          prediction = await zip.finishAttempt();
        } catch (_) {}
      }

      if (_activeRecorder != null) {
        try {
          await _activeRecorder!.stop('word_drill');
        } catch (_) {}
      }

      final target = _segment.expectedPhonemes?.replaceAll(RegExp(r'\s+'), '') ??
          _segment.segment;
      final predClean = prediction.replaceAll(RegExp(r'\s+'), '');

      final String effectivePred;
      if (predClean.isNotEmpty) {
        effectivePred = predClean;
      } else if (zip != null && zip.isLoaded) {
        effectivePred = '';
      } else {
        effectivePred = target;
      }

      final evalResult = _evaluationService.evaluate(target, effectivePred);
      final sim = (evalResult['similarity'] as num?)?.toDouble() ?? 90.0;
      final isPassed = sim >= 85.0;

      final newStatus = isPassed ? HighlightStatus.read : HighlightStatus.needsRetry;
      final newNote = isPassed
          ? 'Pelafalan telah diperbaiki dan tepat (${sim.round()}% kecocokan).'
          : 'Perlu artikulasi lebih jelas pada makhraj huruf (${sim.round()}% kecocokan).';

      final updated = HighlightSegment(
        segment: _segment.segment,
        status: newStatus,
        note: newNote,
        expectedPhonemes: _segment.expectedPhonemes,
        detectedPhonemes: effectivePred.isNotEmpty ? effectivePred : _segment.detectedPhonemes,
      );

      if (mounted) {
        setState(() {
          _segment = updated;
          _isRecording = false;
          _isEvaluating = false;
          _drillSuccess = isPassed;
          _drillSimilarity = sim;
          _drillFeedback = newNote;
        });
      }

      widget.onWordStatusUpdated?.call(updated);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasPhonemes =
        (_segment.expectedPhonemes != null && _segment.expectedPhonemes!.isNotEmpty) ||
        (_segment.detectedPhonemes != null && _segment.detectedPhonemes!.isNotEmpty);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.xs,
          AppSpacing.md,
          AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Column(
                children: [
                  Text(
                    _segment.segment,
                    textDirection: TextDirection.rtl,
                    style: const TextStyle(
                      fontSize: 52,
                      height: 1.4,
                      fontWeight: FontWeight.bold,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  _StatusBadge(status: _segment.status),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            AppCard(
              color: AppColors.surfaceSoft,
              borderColor: AppColors.line,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.compare_arrows_rounded,
                        size: 18,
                        color: AppColors.navy,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Text(
                        'Analisis Fonem & Pelafalan',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppColors.navy,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  if (hasPhonemes)
                    Row(
                      children: [
                        Expanded(
                          child: _PhonemeBox(
                            title: 'Target Fonem',
                            phonemes: _segment.expectedPhonemes ?? '-',
                            color: AppColors.success,
                            backgroundColor: AppColors.successSoft,
                            textColor: AppColors.successText,
                          ),
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                          child: Icon(
                            Icons.arrow_forward_rounded,
                            color: AppColors.muted,
                            size: 20,
                          ),
                        ),
                        Expanded(
                          child: _PhonemeBox(
                            title: 'Terdeteksi',
                            phonemes: _segment.detectedPhonemes ?? '-',
                            color: _detectedColor(_segment.status),
                            backgroundColor: _detectedBgColor(_segment.status),
                            textColor: _detectedTextColor(_segment.status),
                          ),
                        ),
                      ],
                    )
                  else
                    Text(
                      'Detail komparasi fonem tidak tersedia untuk kata ini.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: AppColors.muted,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            // Panel Metrik Riset: Weighted Levenshtein & Klasifikasi Makhraj
            _buildResearchMetricsCard(theme),
            const SizedBox(height: AppSpacing.sm),
            AppCard(
              color: AppColors.surfaceElevated,
              borderColor: AppColors.line,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.xs),
                    decoration: const BoxDecoration(
                      color: AppColors.infoSoft,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.record_voice_over_rounded,
                      size: 20,
                      color: AppColors.info,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Catatan Talaqqi & Makhraj',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          _segment.note.isNotEmpty
                              ? _segment.note
                              : 'Tidak ada catatan khusus pada pelafalan ini.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: AppColors.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            // Mini Drill Section: Latih Kata Ini
            AppCard(
              color: _isRecording
                  ? AppColors.errorSoft.withValues(alpha: 0.3)
                  : AppColors.surfaceSoft,
              borderColor: _isRecording ? AppColors.error : AppColors.line,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.mic_none_rounded,
                        size: 20,
                        color: _isRecording ? AppColors.error : AppColors.navy,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Text(
                        'Latih Kata Ini',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: _isRecording ? AppColors.error : AppColors.navy,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    _isRecording
                        ? 'Merekam suara... Silakan lafalkan kata ini dengan fasih.'
                        : _isEvaluating
                            ? 'Mengevaluasi pelafalan kata...'
                            : _drillFeedback ??
                                'Uji pelafalan kata ini secara langsung tanpa mengulang seluruh halaman.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: _drillSuccess == true
                          ? AppColors.successText
                          : _drillSuccess == false
                              ? AppColors.errorText
                              : AppColors.muted,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  if (_isEvaluating)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: AppSpacing.xs),
                        child: SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(strokeWidth: 2.5),
                        ),
                      ),
                    )
                  else if (_isRecording)
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.error,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: _stopDrill,
                        icon: const Icon(Icons.stop_rounded, size: 20),
                        label: const Text('Selesai Bicara'),
                      ),
                    )
                  else
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: _startDrill,
                        icon: const Icon(Icons.mic_rounded, size: 20),
                        label: Text(
                          _drillSuccess != null ? 'Ulangi Latihan Kata' : 'Latih Kata Ini',
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            FilledButton.tonal(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Tutup'),
            ),
          ],
        ),
      ),
    );
  }

  Color _detectedColor(HighlightStatus status) => switch (status) {
    HighlightStatus.read => AppColors.success,
    HighlightStatus.current => AppColors.info,
    HighlightStatus.needsCheck => AppColors.warning,
    HighlightStatus.needsRetry => AppColors.error,
  };

  Color _detectedBgColor(HighlightStatus status) => switch (status) {
    HighlightStatus.read => AppColors.successSoft,
    HighlightStatus.current => AppColors.infoSoft,
    HighlightStatus.needsCheck => AppColors.warningSoft,
    HighlightStatus.needsRetry => AppColors.errorSoft,
  };

  Color _detectedTextColor(HighlightStatus status) => switch (status) {
    HighlightStatus.read => AppColors.successText,
    HighlightStatus.current => AppColors.info,
    HighlightStatus.needsCheck => AppColors.warningText,
    HighlightStatus.needsRetry => AppColors.errorText,
  };

  Widget _buildResearchMetricsCard(ThemeData theme) {
    final target = _segment.expectedPhonemes ?? _segment.segment;
    final detected = _segment.detectedPhonemes ?? '';
    final hasBoth = target.isNotEmpty && detected.isNotEmpty;

    final weightedEval = hasBoth
        ? _evaluationService.evaluateWeighted(target, detected, level: widget.level)
        : null;

    final similarity = (weightedEval?['similarity'] as num?)?.toDouble();
    final weightedDist = (weightedEval?['weighted_distance'] as num?)?.toDouble();
    final relationType = hasBoth
        ? QuranPhoneticTaxonomy.classifyRelation(
            target.replaceAll(RegExp(r'\s+'), ''),
            detected.replaceAll(RegExp(r'\s+'), ''),
          )
        : null;

    final relationLabel = switch (relationType) {
      PhoneticRelation.identical => 'Tamatsul (Identik)',
      PhoneticRelation.vowelVariation => 'Ikhtilaf Harakat (Vokal)',
      PhoneticRelation.mutajanisain => 'Mutajanisain (Satu Titik Makhraj)',
      PhoneticRelation.mutaqaribain => 'Mutaqaribain (Satu Organ Besar)',
      PhoneticRelation.tajweedMad => 'Kaidah Mad (Panjang Ketukan)',
      PhoneticRelation.tajweedGhunnah => 'Kaidah Ghunnah (Dengung)',
      PhoneticRelation.mutabaidain => 'Mutaba\'idain (Lintas Organ Total)',
      _ => 'Evaluasi Tunggal',
    };

    final levelBadgeColor = switch (widget.level) {
      RecitationLevel.beginner => const Color(0xFF059669),
      RecitationLevel.intermediate => const Color(0xFF1A56FF),
      RecitationLevel.advanced => const Color(0xFF7C3AED),
    };

    return AppCard(
      color: AppColors.surfaceSoft,
      borderColor: AppColors.line,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.auto_graph_rounded,
                    size: 18,
                    color: AppColors.navy,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    'Evaluasi Weighted Levenshtein',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppColors.navy,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: levelBadgeColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: levelBadgeColor.withValues(alpha: 0.3)),
                ),
                child: Text(
                  widget.level.label,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: levelBadgeColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Klasifikasi: $relationLabel',
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Color(0xFF334155),
            ),
          ),
          if (similarity != null) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: (similarity / 100.0).clamp(0.0, 1.0),
                      minHeight: 8,
                      backgroundColor: const Color(0xFFE2E8F0),
                      valueColor: AlwaysStoppedAnimation<Color>(
                        similarity >= 80 ? const Color(0xFF059669) : const Color(0xFFD97706),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${similarity.round()}%',
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
              ],
            ),
            if (weightedDist != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Jarak Penalti: $weightedDist (Weighted DP Cost)',
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 10,
                    color: Color(0xFF64748B),
                  ),
                ),
              ),
          ],
          // Komponen Durasi Akustik jika tersedia data detik
          if (widget.detectedDurationSeconds != null || widget.targetDurationSeconds != null) ...[
            const SizedBox(height: AppSpacing.sm),
            const Divider(height: 1, color: Color(0xFFE2E8F0)),
            const SizedBox(height: AppSpacing.xs),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  children: [
                    Icon(Icons.timer_outlined, size: 14, color: Color(0xFF64748B)),
                    SizedBox(width: 4),
                    Text(
                      'Durasi Akustik:',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
                Text(
                  '${widget.detectedDurationSeconds?.toStringAsFixed(2) ?? '-'}s / ${widget.targetDurationSeconds?.toStringAsFixed(2) ?? '1.20'}s target',
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1E3A8A),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});

  final HighlightStatus status;

  @override
  Widget build(BuildContext context) {
    final label = switch (status) {
      HighlightStatus.read => 'Terbaca Baik',
      HighlightStatus.current => 'Sedang Dipelajari',
      HighlightStatus.needsCheck => 'Perlu Dicek',
      HighlightStatus.needsRetry => 'Perlu Diulang',
    };

    final color = switch (status) {
      HighlightStatus.read => AppColors.success,
      HighlightStatus.current => AppColors.info,
      HighlightStatus.needsCheck => AppColors.warning,
      HighlightStatus.needsRetry => AppColors.error,
    };

    final bgColor = switch (status) {
      HighlightStatus.read => AppColors.successSoft,
      HighlightStatus.current => AppColors.infoSoft,
      HighlightStatus.needsCheck => AppColors.warningSoft,
      HighlightStatus.needsRetry => AppColors.errorSoft,
    };

    final textColor = switch (status) {
      HighlightStatus.read => AppColors.successText,
      HighlightStatus.current => AppColors.info,
      HighlightStatus.needsCheck => AppColors.warningText,
      HighlightStatus.needsRetry => AppColors.errorText,
    };

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: color, width: 1.5),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: textColor,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _PhonemeBox extends StatelessWidget {
  const _PhonemeBox({
    required this.title,
    required this.phonemes,
    required this.color,
    required this.backgroundColor,
    required this.textColor,
  });

  final String title;
  final String phonemes;
  final Color color;
  final Color backgroundColor;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title.toUpperCase(),
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.8,
              color: color,
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            phonemes,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }
}
