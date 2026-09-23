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
import '../../../../features/practice/presentation/widgets/reference_audio_card.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/aqua_screen_scaffold.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../../shared/widgets/smooth_content_transition.dart';
import '../../domain/entities/recording_state.dart';
import '../controllers/recording_controller.dart';
import '../widgets/microphone_permission_card.dart';
import '../widgets/inline_evaluation.dart';
import '../widgets/recording_panel.dart';

/// Realtime recording screen backed by native audio and WebSocket services.
class RecordingScreen extends ConsumerStatefulWidget {
  const RecordingScreen({required this.practiceId, super.key});

  final String practiceId;

  @override
  ConsumerState<RecordingScreen> createState() => _RecordingScreenState();
}

class _RecordingScreenState extends ConsumerState<RecordingScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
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
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final itemState = ref.watch(practiceItemProvider(widget.practiceId));
    final recordingState = ref.watch(recordingControllerProvider);
    final localModelState = ref.watch(localModelControllerProvider);
    final audioState = ref.watch(referenceAudioControllerProvider);
    final neighbors = ref
        .watch(practiceNeighborsProvider(widget.practiceId))
        .valueOrNull;
    final isOnline = ref.watch(connectivityProvider).valueOrNull ?? true;
    final resultId = recordingState.resultId;
    final evaluationState = resultId == null || resultId.isEmpty
        ? null
        : ref.watch(evaluationResultProvider(resultId));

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
            data: (item) => ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.navClearance,
              ),
              children: [
                if (!isOnline) ...[
                  const _OfflineBanner(),
                  const SizedBox(height: AppSpacing.sm),
                ],
                Row(
                  children: [
                    IconButton(
                      onPressed: () => _leaveRecording(item.id, recordingState),
                      icon: const Icon(Icons.arrow_back),
                    ),
                    Expanded(
                      child: Text(
                        'Recording',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                    ),
                    _ReadinessBadge(
                      readiness: recordingState.readiness,
                      engine: recordingState.engine,
                      localModel: localModelState,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                _RecordingAyahHero(
                  arabicText: item.arabicText,
                  alignment: recordingState.alignment,
                  meta: '${item.surahName} · ${item.ayahLabel} · ${item.focus}',
                  focusGlyph: _focusGlyph(item.focus),
                ),
                const SizedBox(height: AppSpacing.md),
                ReferenceAudioCard(
                  item: item,
                  isLoading: audioState.isLoading,
                  isPlaying:
                      audioState.valueOrNull?.isPlaying == true &&
                      audioState.valueOrNull?.activeUrl ==
                          item.referenceAudioUrl,
                  onPlay: () => ref
                      .read(referenceAudioControllerProvider.notifier)
                      .toggle(item.referenceAudioUrl),
                ),
                if (audioState.hasError) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Audio referensi belum dapat diputar. Coba lagi.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.errorText,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                if (recordingState.attempts.isNotEmpty) ...[
                  _AttemptHistory(
                    attempts: recordingState.attempts,
                    activeResultId: resultId,
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                if (evaluationState != null) ...[
                  evaluationState.when(
                    loading: () => const AppCard(
                      borderColor: AppColors.line,
                      child: Row(
                        children: [
                          LoadingBars(color: AppColors.teal),
                          SizedBox(width: AppSpacing.sm),
                          Expanded(child: Text('Menyiapkan evaluasi ringkas...')),
                        ],
                      ),
                    ),
                    error: (error, _) => ErrorStateView(
                      error: error,
                      onRetry: () =>
                          ref.invalidate(evaluationResultProvider(resultId!)),
                    ),
                    data: (result) => InlineEvaluation(result: result),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                if (recordingState.status == RecordingStatus.permissionRequired)
                  MicrophonePermissionCard(
                    message: recordingState.message,
                    onOpenSettings: () => ref
                        .read(recordingControllerProvider.notifier)
                        .openPermissionSettings(),
                  )
                else
                  RecordingPanel(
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
              ],
            ),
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
        title: const Text('Batalkan rekaman?'),
        content: const Text('Rekaman saat ini akan dihapus.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Lanjut merekam'),
          ),
          FilledButton.tonal(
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

class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.warningSoft,
          borderRadius: BorderRadius.circular(AppRadius.medium),
          border: Border.all(color: AppColors.warning),
        ),
        child: const Padding(
          padding: EdgeInsets.all(AppSpacing.sm),
          child: Row(
            children: [
              Icon(Icons.wifi_off_rounded, color: AppColors.warningText),
              SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  'Koneksi terputus. Rekaman tetap aman sampai jaringan kembali.',
                ),
              ),
            ],
          ),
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
    return AppCard(
      color: AppColors.navy,
      borderColor: AppColors.cyan.withValues(alpha: 0.28),
      elevation: AppElevation.level2,
      shadowColor: AppColors.navy.withValues(alpha: 0.24),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Stack(
        children: [
          if (focusGlyph != null)
            Positioned(
              right: -8,
              top: -28,
              child: Text(
                focusGlyph!,
                style: TextStyle(
                  fontSize: 120,
                  height: 1,
                  color: AppColors.surfaceElevated.withValues(alpha: 0.07),
                ),
              ),
            ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _SoftBadge(label: 'Ayat latihan'),
              const SizedBox(height: AppSpacing.md),
              Text.rich(
                TextSpan(children: _spans()),
                textAlign: TextAlign.right,
                textDirection: TextDirection.rtl,
                style: const TextStyle(
                  fontSize: 34,
                  height: 52 / 34,
                  color: AppColors.surfaceElevated,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                meta,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.surfaceElevated.withValues(alpha: 0.74),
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
      if (start > cursor) spans.add(TextSpan(text: arabicText.substring(cursor, start)));
      spans.add(
        TextSpan(
          text: arabicText.substring(start, end),
          style: TextStyle(color: _alignmentColor(segment.status)),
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
    'correct' => AppColors.success,
    'uncertain' => AppColors.warning,
    'incorrect' || 'missed' => AppColors.error,
    _ => AppColors.surfaceElevated,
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
    return Semantics(
      liveRegion: true,
      label: 'Status AI: $label',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: AppSpacing.xs),
          Text(label, style: Theme.of(context).textTheme.labelMedium),
        ],
      ),
    );
  }

  (String, Color) _status() {
    if (engine == RecordingEngine.local || localModel.isReady) {
      return ('Lokal siap', AppColors.success);
    }
    if (localModel.phase == LocalModelPhase.downloading) {
      return (
        'Cloud · ${(localModel.progress * 100).round()}%',
        AppColors.info,
      );
    }
    if (localModel.phase == LocalModelPhase.verifying) {
      return ('Menyiapkan lokal', AppColors.warning);
    }
    return switch (readiness) {
      RecordingReadiness.connecting => ('Menghubungkan', AppColors.info),
      RecordingReadiness.warmingUp => ('Pemanasan AI', AppColors.warning),
      RecordingReadiness.ready => ('Cloud siap', AppColors.success),
      RecordingReadiness.busy => ('Sibuk', AppColors.warning),
      RecordingReadiness.offline => ('Offline', AppColors.error),
    };
  }
}

class _AttemptHistory extends ConsumerWidget {
  const _AttemptHistory({required this.attempts, required this.activeResultId});

  final List<RecordingAttempt> attempts;
  final String? activeResultId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AppCard(
      borderColor: AppColors.line,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Riwayat percobaan',
            style: Theme.of(context).textTheme.titleMedium,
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
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
      child: Row(
        children: [
          Icon(
            isActive ? Icons.radio_button_checked : Icons.check_circle_outline,
            size: 18,
            color: isActive ? AppColors.teal : AppColors.muted,
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(child: Text('Percobaan $number')),
          Text(score == null ? 'Memuat' : '$score'),
        ],
      ),
    );
  }
}

class _SoftBadge extends StatelessWidget {
  const _SoftBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: AppColors.aqua,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}
