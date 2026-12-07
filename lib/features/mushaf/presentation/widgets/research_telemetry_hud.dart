import 'dart:ui';

import 'package:flutter/material.dart';
import '../../../../shared/widgets/per_letter_arabic_word.dart';
import '../../../local_asr/domain/entities/weighted_levenshtein_config.dart';
import '../../domain/entities/page_reading_state.dart';

/// Responsive Neo-Glassy Telemetry & Phoneme Debug Panel for on-device ASR & exhibition demo.
/// - Tablet / Landscape (`isSidePanel: true`): Frosted white side-by-side right panel with live
///   Target vs Detected phonemes and scrollable per-word alignment log.
/// - Mobile (`isSidePanel: false`): Compact frosted docked bar showing live Target vs Detected
///   phonemes and metrics.
class ResearchTelemetryHUD extends StatelessWidget {
  const ResearchTelemetryHUD({
    super.key,
    required this.isActive,
    required this.latencyMs,
    required this.dpCost,
    required this.targetPhoneme,
    required this.livePhoneme,
    required this.accuracyScore,
    required this.level,
    required this.onLevelChanged,
    required this.onClose,
    this.onExportCsv,
    this.tempoCategory = 'Tadwir',
    this.phonemesPerSecond = 0.0,
    this.baselineD1Sec = 0.0,
    this.thresholdMadSec = 0.0,
    this.relativeMadRatio = 0.0,
    this.madDurationPassed = true,
    this.ramUsageMb = 0.0,
    this.wordDetails = const {},
    this.isSidePanel = false,
  });

  final bool isActive;
  final int latencyMs;
  final double dpCost;
  final String targetPhoneme;
  final String livePhoneme;
  final int accuracyScore;
  final RecitationLevel level;
  final ValueChanged<RecitationLevel> onLevelChanged;
  final VoidCallback onClose;
  final VoidCallback? onExportCsv;
  final String tempoCategory;
  final double phonemesPerSecond;
  final double baselineD1Sec;
  final double thresholdMadSec;
  final double relativeMadRatio;
  final bool madDurationPassed;
  final double ramUsageMb;
  final Map<String, WordEvaluationDetail> wordDetails;
  final bool isSidePanel;

  static const _cobalt = Color(0xFF1A56FF);
  static const _cobaltTint = Color(0xFFEFF6FF);
  static const _ink = Color(0xFF0F172A);
  static const _muted = Color(0xFF64748B);
  static const _surfaceSubtle = Color(0xFFF8FAFC);
  static const _border = Color(0xFFE2E8F0);
  static const _emerald = Color(0xFF059669);
  static const _amber = Color(0xFFD97706);
  static const _crimson = Color(0xFFDC2626);

  @override
  Widget build(BuildContext context) {
    final recentDetails = wordDetails.values.toList().reversed.take(12).toList();

    return Container(
      width: isSidePanel ? 336 : null,
      margin: isSidePanel
          ? const EdgeInsets.only(right: 12, top: 4, bottom: 12)
          : const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: _ink.withValues(alpha: 0.07),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.94),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: _cobalt.withValues(alpha: 0.16),
                width: 1.4,
              ),
            ),
            child: Column(
              mainAxisSize: isSidePanel ? MainAxisSize.max : MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header Row: Title + Tempo Pill + Close
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isActive ? _emerald : const Color(0xFF94A3B8),
                          ),
                        ),
                        const SizedBox(width: 7),
                        const Text(
                          'Debug Fonem',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.2,
                            color: _ink,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: _cobaltTint,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: _cobalt.withValues(alpha: 0.2)),
                          ),
                          child: Text(
                            tempoCategory,
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              color: _cobalt,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (onExportCsv != null) ...[
                          InkWell(
                            onTap: onExportCsv,
                            borderRadius: BorderRadius.circular(10),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                              decoration: BoxDecoration(
                                color: _cobaltTint,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: _cobalt.withValues(alpha: 0.25)),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.download_rounded, size: 13, color: _cobalt),
                                  SizedBox(width: 3),
                                  Text(
                                    'CSV',
                                    style: TextStyle(
                                      fontFamily: 'Inter',
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w800,
                                      color: _cobalt,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                        ],
                        InkWell(
                          onTap: onClose,
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: _surfaceSubtle,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: _border),
                            ),
                            child: const Icon(Icons.close_rounded, size: 15, color: _muted),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Metrics 3-Column Grid: Latency ms, Weighted DP Cost, Live Accuracy
                Row(
                  children: [
                    Expanded(
                      child: _buildMetricTile(
                        label: 'LATENSI',
                        value: '$latencyMs ms',
                        subtext: ramUsageMb > 0
                            ? 'RAM ${ramUsageMb.toStringAsFixed(0)} MB'
                            : 'ONNX INT8',
                        color: _cobalt,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildMetricTile(
                        label: 'WLD COST',
                        value: dpCost.toStringAsFixed(2),
                        subtext: baselineD1Sec > 0
                            ? 'd1 ${(baselineD1Sec * 1000).round()}ms'
                            : '${phonemesPerSecond.toStringAsFixed(1)} ph/s',
                        color: _amber,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildMetricTile(
                        label: 'SKOR',
                        value: '$accuracyScore%',
                        subtext: accuracyScore >= 80 ? 'Lulus' : 'Latihan',
                        color: accuracyScore >= 80 ? _emerald : _crimson,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Live Speaker-Relative Harakat & Tempo Calibration Bar (d1 vs T_mad = 1.7 * d1)
                _buildTempoCalibrationBar(),
                const SizedBox(height: 10),

                // Target vs Detected Phoneme Live Comparison Box
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
                  decoration: BoxDecoration(
                    color: _surfaceSubtle,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildPhonemeRow(
                        label: 'TARGET',
                        value: targetPhoneme.isEmpty ? 'Belum ada ayat aktif' : targetPhoneme,
                        pillBg: _cobaltTint,
                        pillText: _cobalt,
                        valueColor: targetPhoneme.isEmpty ? const Color(0xFF94A3B8) : _ink,
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 6),
                        child: Divider(height: 1, color: _border),
                      ),
                      _buildPhonemeRow(
                        label: 'DETEKSI',
                        value: livePhoneme.isEmpty ? 'Menunggu mikrofon...' : livePhoneme,
                        pillBg: const Color(0xFFECFDF5),
                        pillText: _emerald,
                        valueColor: livePhoneme.isEmpty ? const Color(0xFF94A3B8) : _ink,
                      ),
                    ],
                  ),
                ),

                if (isSidePanel) ...[
                  const SizedBox(height: 12),
                  const Text(
                    'PERBANDINGAN PER KATA',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.4,
                      color: _muted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Expanded(
                    child: recentDetails.isEmpty
                        ? Container(
                            alignment: Alignment.center,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: _surfaceSubtle,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: _border),
                            ),
                            child: const Text(
                              'Tekan mikrofon & baca ayat\nuntuk melihat target vs deteksi fonem.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 11,
                                height: 1.45,
                                color: _muted,
                              ),
                            ),
                          )
                        : ListView.separated(
                            itemCount: recentDetails.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 8),
                            itemBuilder: (_, idx) => _buildWordDetailTile(recentDetails[idx]),
                          ),
                  ),
                ],

                const SizedBox(height: 10),

                // Level Selector Chips
                Row(
                  children: [
                    const Text(
                      'LEVEL',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.4,
                        color: _muted,
                      ),
                    ),
                    const SizedBox(width: 8),
                    for (final lvl in RecitationLevel.values) ...[
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: InkWell(
                          onTap: () => onLevelChanged(lvl),
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                            decoration: BoxDecoration(
                              color: level == lvl ? _cobalt : _surfaceSubtle,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: level == lvl ? _cobalt : _border,
                              ),
                            ),
                            child: Text(
                              lvl.label,
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: level == lvl ? Colors.white : _muted,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTempoCalibrationBar() {
    final hasReading = baselineD1Sec > 0 || relativeMadRatio > 0;
    final d1Ms = (baselineD1Sec * 1000).round();
    final tMadMs = ((thresholdMadSec > 0 ? thresholdMadSec : baselineD1Sec * 1.7) * 1000).round();
    final ratio = relativeMadRatio.clamp(0.0, 2.5);
    final fillFraction = (ratio / 2.5).clamp(0.0, 1.0);
    // Garis ambang batas 1.7x dari skala penuh 2.5x -> posisi 68%
    const thresholdFraction = 1.7 / 2.5;
    final passed = madDurationPassed && ratio >= 1.7;
    final statusColor = !hasReading ? _muted : (passed ? _emerald : _amber);
    final statusBg = !hasReading
        ? _surfaceSubtle
        : (passed ? const Color(0xFFECFDF5) : const Color(0xFFFFFBEB));
    final statusText = !hasReading
        ? 'Kalibrasi d1...'
        : (passed
            ? 'Mad Terpenuhi · ${ratio.toStringAsFixed(1)}× d1'
            : 'Mad Pendek · ${ratio.toStringAsFixed(1)}× d1');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: _surfaceSubtle,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: hasReading ? statusColor.withValues(alpha: 0.35) : _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                hasReading
                    ? 'TEMPO $tempoCategory · d1=${d1Ms}ms · T=${tMadMs}ms'
                    : 'NORMALISASI TEMPO ($tempoCategory)',
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 8.5,
                  fontWeight: FontWeight.w800,
                  color: _muted,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: statusBg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  statusText,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 8.5,
                    fontWeight: FontWeight.w800,
                    color: statusColor,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 8,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final fullW = constraints.maxWidth;
                final barW = fullW * fillFraction;
                final thresholdX = fullW * thresholdFraction;
                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFE2E8F0),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 120),
                      curve: Curves.easeOut,
                      width: barW,
                      decoration: BoxDecoration(
                        color: statusColor,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    Positioned(
                      left: thresholdX - 1,
                      top: -2,
                      bottom: -2,
                      child: Container(
                        width: 2,
                        decoration: BoxDecoration(
                          color: _ink.withValues(alpha: 0.75),
                          borderRadius: BorderRadius.circular(1),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPhonemeRow({
    required String label,
    required String value,
    required Color pillBg,
    required Color pillText,
    required Color valueColor,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 56,
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
          decoration: BoxDecoration(
            color: pillBg,
            borderRadius: BorderRadius.circular(6),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 8.5,
              fontWeight: FontWeight.w800,
              color: pillText,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            textDirection: TextDirection.rtl,
            style: TextStyle(
              fontFamily: 'monospace',
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: valueColor,
            ),
            maxLines: isSidePanel ? 2 : 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildWordDetailTile(WordEvaluationDetail detail) {
    final (statusColor, statusBg) = switch (detail.status) {
      WordFeedbackStatus.passed => (_emerald, const Color(0xFFECFDF5)),
      WordFeedbackStatus.tajweedWarn => (_amber, const Color(0xFFFFFBEB)),
      WordFeedbackStatus.makhrajError => (_crimson, const Color(0xFFFEF2F2)),
      _ => (_muted, _surfaceSubtle),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: statusColor.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              PerLetterArabicWord(
                word: detail.arabicText,
                style: const TextStyle(
                  fontFamily: 'LPMQ',
                  fontSize: 19,
                  color: _ink,
                ),
                letterStatuses: PerLetterArabicWord.diffFromPhonemes(
                  arabicWord: detail.arabicText,
                  targetPhonemes: detail.targetPhonemes,
                  detectedPhonemes: detail.detectedPhonemes,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: statusBg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${detail.similarity.round()}%',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          _buildPhonemeRow(
            label: 'TARGET',
            value: detail.targetPhonemes,
            pillBg: _cobaltTint,
            pillText: _cobalt,
            valueColor: _ink,
          ),
          const SizedBox(height: 4),
          _buildPhonemeRow(
            label: 'DETEKSI',
            value: detail.detectedPhonemes.isEmpty ? '-' : detail.detectedPhonemes,
            pillBg: statusBg,
            pillText: statusColor,
            valueColor: _ink,
          ),
        ],
      ),
    );
  }

  Widget _buildMetricTile({
    required String label,
    required String value,
    required String subtext,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
      decoration: BoxDecoration(
        color: _surfaceSubtle,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 8.5,
              fontWeight: FontWeight.w700,
              color: _muted,
              letterSpacing: 0.4,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 14,
              fontWeight: FontWeight.w900,
              fontFeatures: const [FontFeature.tabularFigures()],
              color: color,
            ),
          ),
          Text(
            subtext,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 8.5,
              fontWeight: FontWeight.w600,
              color: _muted,
            ),
          ),
        ],
      ),
    );
  }
}
