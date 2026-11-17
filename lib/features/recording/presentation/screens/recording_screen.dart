import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../../../../core/network/connectivity_provider.dart';
import '../../../../features/evaluation/presentation/controllers/evaluation_controller.dart';
import '../../../../features/local_asr/domain/local_model_state.dart';
import '../../../../features/local_asr/presentation/local_model_controller.dart';
import '../../../../features/practice/presentation/controllers/practice_controller.dart';
import '../../../../features/practice/presentation/controllers/reference_audio_controller.dart';
import '../../../../shared/widgets/aqua_screen_scaffold.dart';
import '../../../../shared/widgets/smooth_content_transition.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../domain/entities/recording_state.dart';
import '../controllers/recording_controller.dart';
import '../widgets/inline_evaluation.dart';
import '../widgets/microphone_permission_card.dart';
import '../widgets/recording_panel.dart';

/// Realtime recording screen backed by native audio and WebSocket services,
/// refined into Neo-Glassy style with tablet support and smooth entrance animations.
class RecordingScreen extends ConsumerStatefulWidget {
  const RecordingScreen({required this.practiceId, super.key});

  final String practiceId;

  @override
  ConsumerState<RecordingScreen> createState() => _RecordingScreenState();
}

class _RecordingScreenState extends ConsumerState<RecordingScreen>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  late final AnimationController _staggerController;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _staggerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..forward();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(recordingControllerProvider.notifier).prepare(widget.practiceId);
    });
  }

  @override
  void didUpdateWidget(covariant RecordingScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.practiceId == widget.practiceId) return;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await ref.read(referenceAudioControllerProvider.notifier).stop();
      await ref
          .read(recordingControllerProvider.notifier)
          .prepare(widget.practiceId);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      ref.read(recordingControllerProvider.notifier).pauseForInterruption();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _staggerController.dispose();
    super.dispose();
  }

  Widget _staggeredItem({
    required double start,
    required double end,
    required Widget child,
    double slideY = 20.0,
    double slideX = 0.0,
  }) {
    return AnimatedBuilder(
      animation: _staggerController,
      builder: (context, _) {
        if (MediaQuery.disableAnimationsOf(context)) {
          return child;
        }

        final curve = CurvedAnimation(
          parent: _staggerController,
          curve: Interval(start, end, curve: Curves.easeOutQuart),
        );

        final opacity = curve.value.clamp(0.0, 1.0);
        final offsetY = slideY * (1.0 - curve.value);
        final offsetX = slideX * (1.0 - curve.value);

        return Opacity(
          opacity: opacity,
          child: Transform.translate(
            offset: Offset(offsetX, offsetY),
            child: child,
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final itemState = ref.watch(practiceItemProvider(widget.practiceId));
    final recordingState = ref.watch(recordingControllerProvider);
    final localModelState = ref.watch(localModelControllerProvider);
    final neighbors = ref
        .watch(practiceNeighborsProvider(widget.practiceId))
        .valueOrNull;
    final isOnline = ref.watch(connectivityProvider).valueOrNull ?? true;
    final resultId = recordingState.resultId;
    final evaluationState = resultId == null || resultId.isEmpty
        ? null
        : ref.watch(evaluationResultProvider(resultId));

    final isWideTablet = MediaQuery.sizeOf(context).width >= 840;
    final navigationLocked =
        recordingState.status == RecordingStatus.uploading ||
        recordingState.status == RecordingStatus.processing;

    return PopScope(
      canPop: !navigationLocked,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && navigationLocked) _showNavigationLocked();
      },
      child: AquaScreenScaffold(
        child: SmoothContentTransition(
          child: itemState.when(
            loading: () => const LoadingState(message: 'Menyiapkan rekaman...'),
            error: (error, _) => ErrorStateView(error: error),
            data: (item) {
              // Header Row
              final headerWidget = _staggeredItem(
                start: 0.00,
                end: 0.35,
                slideY: -14.0,
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => _leaveRecording(item.id, recordingState),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF0F172A).withValues(alpha: 0.04),
                              blurRadius: 8,
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.arrow_back_rounded,
                          color: Color(0xFF0F172A),
                          size: 20,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Recording',
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F172A),
                              letterSpacing: -0.4,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            '${item.surahName} • Ayat ${item.ayahLabel}',
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                    _ReadinessBadge(
                      readiness: recordingState.readiness,
                      engine: recordingState.engine,
                      localModel: localModelState,
                    ),
                  ],
                ),
              );

              // Ayah Hero Module
              final ayahHeroModule = _staggeredItem(
                start: 0.15,
                end: 0.50,
                slideY: 18.0,
                child: _RecordingAyahHero(
                  arabicText: item.arabicText,
                  alignment: recordingState.alignment,
                  meta: '${item.surahName} • Ayat ${item.ayahLabel} • Fokus: ${item.focus}',
                  focusGlyph: _focusGlyph(item.focus),
                ),
              );

              // Attempt History Module
              final attemptHistoryModule = recordingState.attempts.isEmpty
                  ? null
                  : _staggeredItem(
                      start: 0.22,
                      end: 0.58,
                      slideY: 16.0,
                      child: _AttemptHistory(
                        attempts: recordingState.attempts,
                        activeResultId: resultId,
                      ),
                    );

              // Inline Evaluation Module (if result available)
              final evaluationModule = evaluationState == null
                  ? null
                  : _staggeredItem(
                      start: 0.30,
                      end: 0.70,
                      slideY: 20.0,
                      child: evaluationState.when(
                        loading: () => const LoadingBars(),
                        error: (error, _) => ErrorStateView(
                          error: error,
                          onRetry: () => ref
                              .read(recordingControllerProvider.notifier)
                              .retrySubmission(),
                        ),
                        data: (result) => InlineEvaluation(result: result),
                      ),
                    );

              // Recording Panel Module
              final panelModule = _staggeredItem(
                start: 0.28,
                end: 0.65,
                slideY: 18.0,
                child: RecordingPanel(
                  state: recordingState,
                  localReady: localModelState.isReady,
                  onStart: () => ref
                      .read(recordingControllerProvider.notifier)
                      .start(item.id),
                  onStop: () =>
                      ref.read(recordingControllerProvider.notifier).stop(),
                  onCancel: () => ref
                      .read(recordingControllerProvider.notifier)
                      .cancelAttempt(),
                  onRetry: () =>
                      ref.read(recordingControllerProvider.notifier).reset(),
                  onRetryUpload: () => ref
                      .read(recordingControllerProvider.notifier)
                      .retrySubmission(),
                  onPrevious: neighbors?.previous == null
                      ? null
                      : () => _switchPractice(neighbors!.previous!.id),
                  onNext: neighbors?.next == null
                      ? null
                      : () => _switchPractice(neighbors!.next!.id),
                ),
              );

              return ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.md,
                  AppSpacing.md,
                  400.0, // Floating dock / clearance
                ),
                children: [
                  if (!isOnline) ...[
                    const _OfflineBanner(),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                  headerWidget,
                  const SizedBox(height: AppSpacing.md),
                  if (recordingState.status == RecordingStatus.permissionRequired) ...[
                    MicrophonePermissionCard(
                      onOpenSettings: () => ref
                          .read(recordingControllerProvider.notifier)
                          .openPermissionSettings(),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],

                  if (isWideTablet)
                    // Tablet Layout (>=840): 2-Column Grid
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 12,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              ayahHeroModule,
                              if (attemptHistoryModule != null) ...[
                                const SizedBox(height: AppSpacing.md),
                                attemptHistoryModule,
                              ],
                              if (evaluationModule != null) ...[
                                const SizedBox(height: AppSpacing.md),
                                evaluationModule,
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          flex: 10,
                          child: panelModule,
                        ),
                      ],
                    )
                  else ...[
                    // Mobile Layout (<840): Single Column Sequence
                    ayahHeroModule,
                    if (attemptHistoryModule != null) ...[
                      const SizedBox(height: AppSpacing.md),
                      attemptHistoryModule,
                    ],
                    if (evaluationModule != null) ...[
                      const SizedBox(height: AppSpacing.md),
                      evaluationModule,
                    ],
                    const SizedBox(height: AppSpacing.md),
                    panelModule,
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  String? _focusGlyph(String focus) {
    final match = RegExp(r'[\u0600-\u06FF]').firstMatch(focus);
    return match?.group(0);
  }

  Future<void> _switchPractice(String practiceId) async {
    final controller = ref.read(recordingControllerProvider.notifier);
    await ref.read(referenceAudioControllerProvider.notifier).stop();
    await controller.switchPractice(practiceId);
    if (mounted) context.go('/recording/$practiceId');
  }

  Future<void> _leaveRecording(
    String practiceId,
    RecordingState recordingState,
  ) async {
    if (recordingState.status == RecordingStatus.uploading ||
        recordingState.status == RecordingStatus.processing) {
      await _showNavigationLocked();
      return;
    }
    if (recordingState.status == RecordingStatus.recording ||
        recordingState.status == RecordingStatus.paused) {
      final cancel = await _confirmCancel();
      if (!cancel) return;
    }
    if (mounted) context.go('/practice/$practiceId');
  }

  Future<bool> _confirmCancel() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        title: const Text('Batalkan rekaman?'),
        content: const Text('Rekaman saat ini akan dihapus.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Lanjut merekam'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Batalkan rekaman'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(recordingControllerProvider.notifier).cancel();
      return true;
    }
    return false;
  }

  Future<void> _showNavigationLocked() {
    return showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        title: const Text('Sedang memproses bacaan'),
        content: const Text(
          'Tunggu sampai audio selesai dikirim dan evaluasi awal tersedia.',
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tetap di sini'),
          ),
        ],
      ),
    );
  }
}

class _AttemptHistory extends ConsumerWidget {
  const _AttemptHistory({required this.attempts, required this.activeResultId});

  final List<RecordingAttempt> attempts;
  final String? activeResultId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Riwayat percobaan',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          for (final attempt in attempts)
            _AttemptRow(
              number: attempt.number,
              isActive: attempt.resultId == activeResultId,
              score: ref
                  .watch(evaluationResultProvider(attempt.resultId))
                  .valueOrNull
                  ?.matchScore,
            ),
        ],
      ),
    );
  }
}

class _AttemptRow extends StatelessWidget {
  const _AttemptRow({
    required this.number,
    required this.isActive,
    required this.score,
  });

  final int number;
  final bool isActive;
  final int? score;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xs),
      child: Row(
        children: [
          Text(
            'Percobaan #$number',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              fontWeight: isActive ? FontWeight.w800 : FontWeight.w600,
              color: isActive ? const Color(0xFF1A56FF) : const Color(0xFF0F172A),
            ),
          ),
          const Spacer(),
          Text(
            score == null ? '...' : '$score%',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: isActive ? const Color(0xFF1A56FF) : const Color(0xFF64748B),
            ),
          ),
        ],
      ),
    );
  }
}

class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFFFFF7ED),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFFFEDD5)),
        ),
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: const Row(
          children: [
            Icon(Icons.wifi_off_rounded, color: Color(0xFFEA580C), size: 18),
            SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Text(
                'Koneksi terputus. AI lokal tetap aktif mengevaluasi bacaan.',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF7C2D12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecordingAyahHero extends StatelessWidget {
  const _RecordingAyahHero({
    required this.arabicText,
    required this.meta,
    required this.alignment,
    required this.focusGlyph,
  });

  final String arabicText;
  final String meta;
  final List<AlignmentSegment> alignment;
  final String? focusGlyph;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.05),
            blurRadius: 18,
            offset: const Offset(0, 5),
          ),
          BoxShadow(
            color: const Color(0xFF1A56FF).withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Stack(
        children: [
          if (focusGlyph != null)
            Positioned(
              right: -6,
              top: -30,
              child: Text(
                focusGlyph!,
                style: TextStyle(
                  fontFamily: 'LPMQIsepMisbah',
                  fontFamilyFallback: const ['Noto Naskh Arabic', 'Amiri'],
                  fontSize: 120,
                  height: 1,
                  color: const Color(0xFF1A56FF).withValues(alpha: 0.06),
                ),
              ),
            ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1A56FF).withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: const Color(0xFF1A56FF).withValues(alpha: 0.18),
                      ),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.menu_book_rounded,
                          size: 13,
                          color: Color(0xFF1A56FF),
                        ),
                        SizedBox(width: 5),
                        Text(
                          'Ayat Latihan Qira\'ah',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            color: Color(0xFF1A56FF),
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text.rich(
                TextSpan(children: _spans()),
                textAlign: TextAlign.center,
                textDirection: TextDirection.rtl,
                style: const TextStyle(
                  fontFamily: 'LPMQIsepMisbah',
                  fontFamilyFallback: ['Noto Naskh Arabic', 'Amiri'],
                  fontSize: 34,
                  height: 2.0,
                  color: Color(0xFF0F172A),
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 14),
              const Divider(height: 1, color: Color(0xFFE2E8F0)),
              const SizedBox(height: 10),
              Text(
                meta,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF64748B),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  List<InlineSpan> _spans() {
    if (alignment.isEmpty) return [TextSpan(text: arabicText)];
    final spans = <InlineSpan>[];
    var cursor = 0;
    for (final segment in alignment) {
      final start = segment.start.clamp(cursor, arabicText.length);
      final end = segment.end.clamp(start, arabicText.length);
      if (start > cursor) {
        spans.add(TextSpan(text: arabicText.substring(cursor, start)));
      }
      spans.add(
        TextSpan(
          text: arabicText.substring(start, end),
          style: TextStyle(
            color: _alignmentColor(segment.status),
            fontWeight: FontWeight.w900,
          ),
        ),
      );
      cursor = end;
    }
    if (cursor < arabicText.length) {
      spans.add(TextSpan(text: arabicText.substring(cursor)));
    }
    return spans;
  }

  Color _alignmentColor(String status) => switch (status) {
    'correct' => const Color(0xFF059669),
    'uncertain' => const Color(0xFFEA580C),
    'incorrect' || 'missed' => const Color(0xFFDC2626),
    _ => const Color(0xFF0F172A),
  };
}

class _ReadinessBadge extends StatelessWidget {
  const _ReadinessBadge({
    required this.readiness,
    required this.engine,
    required this.localModel,
  });

  final RecordingReadiness readiness;
  final RecordingEngine engine;
  final LocalModelState localModel;

  @override
  Widget build(BuildContext context) {
    final (label, color) = _status();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.04),
            blurRadius: 4,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: Color(0xFF0F172A),
            ),
          ),
        ],
      ),
    );
  }

  (String, Color) _status() {
    if (engine == RecordingEngine.local || localModel.isReady) {
      return ('Lokal siap', const Color(0xFF059669));
    }
    if (localModel.phase == LocalModelPhase.downloading) {
      return (
        'Cloud • ${(localModel.progress * 100).round()}%',
        const Color(0xFF1A56FF),
      );
    }
    if (localModel.phase == LocalModelPhase.verifying) {
      return ('Menyiapkan AI', const Color(0xFFEA580C));
    }
    return switch (readiness) {
      RecordingReadiness.connecting => ('Menghubungkan', const Color(0xFF1A56FF)),
      RecordingReadiness.warmingUp => ('Pemanasan AI', const Color(0xFFEA580C)),
      RecordingReadiness.ready => ('Cloud siap', const Color(0xFF059669)),
      RecordingReadiness.busy => ('AI Sibuk', const Color(0xFFEA580C)),
      RecordingReadiness.offline => ('Offline', const Color(0xFFDC2626)),
    };
  }
}
