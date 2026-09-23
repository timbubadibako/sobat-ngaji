import 'package:flutter/material.dart';

import '../../../../app/theme.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../domain/entities/recording_state.dart';
import 'waveform.dart';

/// Main recording control panel with duration and retry/continue actions.
class RecordingPanel extends StatelessWidget {
  const RecordingPanel({
    required this.state,
    required this.onStart,
    required this.onStop,
    required this.onCancel,
    required this.onRetry,
    required this.onRetryUpload,
    required this.localReady,
    this.onPrevious,
    this.onNext,
    super.key,
  });

  final RecordingState state;
  final VoidCallback onStart;
  final VoidCallback onStop;
  final VoidCallback onCancel;
  final VoidCallback onRetry;
  final VoidCallback onRetryUpload;
  final bool localReady;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final status = state.status;
    final isRecording = status == RecordingStatus.recording;
    final showRecordControl =
        status == RecordingStatus.idle ||
        status == RecordingStatus.completed ||
        isRecording;

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      borderColor: AppColors.line,
      elevation: AppElevation.level1,
      shadowColor: AppColors.ink.withValues(alpha: 0.12),
      child: Column(
        children: [
          RecordingTimer(duration: state.duration),
          if (showRecordControl) ...[
            const SizedBox(height: AppSpacing.md),
            if (status == RecordingStatus.completed)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _AyahNavigationButton(
                    tooltip: 'Ayat sebelumnya',
                    icon: Icons.chevron_left_rounded,
                    onPressed: onPrevious,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  RecordButton(
                    isRecording: isRecording,
                    enabled:
                        localReady || state.readiness == RecordingReadiness.ready,
                    onPressStart: onStart,
                    onPressEnd: onStop,
                    onCancel: onCancel,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  _AyahNavigationButton(
                    tooltip: 'Ayat berikutnya',
                    icon: Icons.chevron_right_rounded,
                    onPressed: onNext,
                  ),
                ],
              )
            else
              RecordButton(
                isRecording: isRecording,
                enabled:
                    localReady || state.readiness == RecordingReadiness.ready,
                onPressStart: onStart,
                onPressEnd: onStop,
                onCancel: onCancel,
              ),
          ],
          const SizedBox(height: AppSpacing.md),
          Waveform(
            active: isRecording,
            amplitude: state.amplitude,
            spectrum: state.spectrum,
          ),
          if (status == RecordingStatus.uploading) ...[
            const SizedBox(height: AppSpacing.md),
            LinearProgressIndicator(
              value: state.uploadProgress,
              minHeight: 7,
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text('${(state.uploadProgress * 100).round()}%'),
          ],
          const SizedBox(height: AppSpacing.md),
          Text(
            state.message ?? _statusLabel(status),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.sm),
          if (status == RecordingStatus.failed)
            FilledButton.tonalIcon(
              onPressed: state.audioFilePath == null ? onRetry : onRetryUpload,
              icon: const Icon(Icons.refresh),
              label: Text(
                state.audioFilePath == null
                    ? 'Coba rekam ulang'
                    : 'Coba kirim lagi',
              ),
            ),
        ],
      ),
    );
  }

  String _statusLabel(RecordingStatus status) {
    return switch (status) {
      RecordingStatus.idle => 'Dengarkan referensi, lalu mulai rekam.',
      RecordingStatus.permissionRequired => 'Izin mikrofon diperlukan.',
      RecordingStatus.recording => 'Merekam. Jaga tempo tetap stabil.',
      RecordingStatus.paused => 'Rekaman dijeda.',
      RecordingStatus.uploading => 'Mengirim audio...',
      RecordingStatus.processing => 'AI memproses evaluasi awal...',
      RecordingStatus.completed => 'Evaluasi awal sudah siap.',
      RecordingStatus.failed => 'Rekaman belum berhasil dibuat.',
    };
  }
}

class _AyahNavigationButton extends StatelessWidget {
  const _AyahNavigationButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton.filledTonal(
      onPressed: onPressed,
      tooltip: tooltip,
      icon: Icon(icon),
      style: IconButton.styleFrom(minimumSize: const Size.square(48)),
    );
  }
}

/// Large record/stop button.
class RecordButton extends StatefulWidget {
  const RecordButton({
    required this.isRecording,
    required this.enabled,
    required this.onPressStart,
    required this.onPressEnd,
    required this.onCancel,
    super.key,
  });

  final bool isRecording;
  final bool enabled;
  final VoidCallback onPressStart;
  final VoidCallback onPressEnd;
  final VoidCallback onCancel;

  @override
  State<RecordButton> createState() => _RecordButtonState();
}

class _RecordButtonState extends State<RecordButton> {
  static const _cancelDistance = 72.0;
  int? _pointer;
  Offset? _startPosition;
  bool _cancelArmed = false;

  void _handleDown(PointerDownEvent event) {
    if (!widget.enabled || _pointer != null) return;
    _pointer = event.pointer;
    _startPosition = event.position;
    _cancelArmed = false;
    if (!widget.isRecording) widget.onPressStart();
  }

  void _handleMove(PointerMoveEvent event) {
    if (event.pointer != _pointer || _startPosition == null) return;
    final armed = event.position.dy - _startPosition!.dy >= _cancelDistance;
    if (armed != _cancelArmed) setState(() => _cancelArmed = armed);
  }

  void _handleUp(PointerEvent event) {
    if (event.pointer != _pointer) return;
    final shouldCancel = _cancelArmed;
    _resetGesture();
    if (shouldCancel) {
      widget.onCancel();
    } else if (widget.isRecording) {
      widget.onPressEnd();
    }
  }

  void _handleCancel(PointerCancelEvent event) {
    if (event.pointer != _pointer) return;
    _resetGesture();
    if (widget.isRecording) widget.onCancel();
  }

  void _resetGesture() {
    _pointer = null;
    _startPosition = null;
    if (_cancelArmed && mounted) setState(() => _cancelArmed = false);
  }

  @override
  Widget build(BuildContext context) {
    final label = widget.enabled
        ? 'Tekan dan tahan untuk merekam, geser ke bawah untuk membatalkan'
        : 'AI belum siap';
    return Semantics(
      button: true,
      enabled: widget.enabled,
      label: label,
      onTap: widget.enabled
          ? (widget.isRecording ? widget.onPressEnd : widget.onPressStart)
          : null,
      child: ExcludeSemantics(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Listener(
              onPointerDown: _handleDown,
              onPointerMove: _handleMove,
              onPointerUp: _handleUp,
              onPointerCancel: _handleCancel,
              child: AnimatedSlide(
                duration: AppMotion.fast,
                offset: _cancelArmed ? const Offset(0, 0.22) : Offset.zero,
                child: AnimatedContainer(
                  key: const ValueKey('recording-main-action'),
                  duration: AppMotion.fast,
                  width: 108,
                  height: 108,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: !widget.enabled
                        ? AppColors.muted
                        : _cancelArmed
                        ? AppColors.warning
                        : widget.isRecording
                        ? AppColors.error
                        : AppColors.navy,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.error.withValues(alpha: 0.24),
                        blurRadius: widget.isRecording ? 18 : 8,
                      ),
                    ],
                  ),
                  child: Icon(
                    _cancelArmed
                        ? Icons.close_rounded
                        : widget.isRecording
                        ? Icons.mic_rounded
                        : Icons.mic_none_rounded,
                    size: 34,
                    color: AppColors.surfaceElevated,
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              _cancelArmed
                  ? 'Lepas untuk batalkan'
                  : widget.isRecording
                  ? 'Lepas untuk selesai · geser turun untuk batal'
                  : 'Tekan dan tahan',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: _cancelArmed
                    ? AppColors.warningText
                    : widget.isRecording
                    ? AppColors.errorText
                    : AppColors.navy,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Readable recording timer.
class RecordingTimer extends StatelessWidget {
  const RecordingTimer({required this.duration, super.key});

  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');

    return Text(
      '$minutes:$seconds',
      style: Theme.of(context).textTheme.headlineLarge,
    );
  }
}
