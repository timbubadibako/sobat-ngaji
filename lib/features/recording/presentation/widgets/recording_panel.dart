import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../../../../app/theme.dart';
import '../../domain/entities/recording_state.dart';
import 'waveform.dart';

/// Main recording control panel with Neo-Glassy style, timer, and reactive mic button.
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
          if (isRecording)
            BoxShadow(
              color: const Color(0xFFDC2626).withValues(alpha: 0.15),
              blurRadius: 20,
              offset: const Offset(0, 4),
            ),
        ],
      ),
      child: Column(
        children: [
          // Timer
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
                  const SizedBox(width: AppSpacing.md),
                  RecordButton(
                    isRecording: isRecording,
                    enabled:
                        localReady || state.readiness == RecordingReadiness.ready,
                    onPressStart: onStart,
                    onPressEnd: onStop,
                    onCancel: onCancel,
                  ),
                  const SizedBox(width: AppSpacing.md),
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

          // Realtime Waveform
          Waveform(
            active: isRecording,
            amplitude: state.amplitude,
            spectrum: state.spectrum,
          ),
          if (status == RecordingStatus.uploading) ...[
            const SizedBox(height: AppSpacing.md),
            LinearProgressIndicator(
              value: state.uploadProgress,
              minHeight: 6,
              borderRadius: BorderRadius.circular(4),
              backgroundColor: const Color(0xFFE2E8F0),
              valueColor: const AlwaysStoppedAnimation(Color(0xFF1A56FF)),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              '${(state.uploadProgress * 100).round()}%',
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: Color(0xFF64748B),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),

          // Status Narrative
          Text(
            state.message ?? _statusLabel(status),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: isRecording
                  ? const Color(0xFFDC2626)
                  : const Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          if (status == RecordingStatus.failed)
            FilledButton.tonalIcon(
              onPressed: state.audioFilePath == null ? onRetry : onRetryUpload,
              icon: const Icon(Icons.refresh_rounded),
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
      RecordingStatus.idle => 'Tekan & tahan mikrofon, lalu baca ayat dengan fasih.',
      RecordingStatus.permissionRequired => 'Izin mikrofon diperlukan.',
      RecordingStatus.recording => 'Merekam. Jaga tempo tetap stabil.',
      RecordingStatus.paused => 'Rekaman dijeda.',
      RecordingStatus.uploading => 'Mengirim audio ke AI...',
      RecordingStatus.processing => 'AI sedang menganalisis makhraj & tajwid...',
      RecordingStatus.completed => 'Evaluasi awal siap. Ketuk untuk dengar hasil.',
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
    return IconButton(
      onPressed: onPressed,
      tooltip: tooltip,
      icon: Icon(icon),
      style: IconButton.styleFrom(
        backgroundColor: const Color(0xFFF1F5F9),
        foregroundColor: const Color(0xFF0F172A),
        minimumSize: const Size.square(48),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
      ),
    );
  }
}

/// Readable recording timer in Neo font.
class RecordingTimer extends StatelessWidget {
  const RecordingTimer({required this.duration, super.key});

  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');

    return Text(
      '$minutes:$seconds',
      style: const TextStyle(
        fontFamily: 'Inter',
        fontSize: 32,
        fontWeight: FontWeight.w800,
        color: Color(0xFF0F172A),
        letterSpacing: -0.5,
      ),
    );
  }
}

/// Large record/stop button with Neo styling and hold-to-record gesture.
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
  Timer? _beatTimer;
  int _beatElapsedMs = 0;

  @override
  void didUpdateWidget(covariant RecordButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isRecording && !oldWidget.isRecording) {
      _startBeatTimer();
    } else if (!widget.isRecording && oldWidget.isRecording) {
      _stopBeatTimer();
    }
  }

  @override
  void dispose() {
    _beatTimer?.cancel();
    super.dispose();
  }

  void _startBeatTimer() {
    _beatTimer?.cancel();
    _beatElapsedMs = 0;
    _beatTimer = Timer.periodic(const Duration(milliseconds: 50), (timer) {
      if (!mounted) return;
      setState(() {
        _beatElapsedMs += 50;
      });
    });
  }

  void _stopBeatTimer() {
    _beatTimer?.cancel();
    _beatTimer = null;
    if (mounted) {
      setState(() {
        _beatElapsedMs = 0;
      });
    }
  }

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
                  width: 104,
                  height: 104,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: !widget.enabled
                        ? null
                        : _cancelArmed
                        ? const LinearGradient(
                            colors: [Color(0xFFEA580C), Color(0xFFC2410C)],
                          )
                        : widget.isRecording
                        ? const LinearGradient(
                            colors: [Color(0xFFEF4444), Color(0xFFDC2626)],
                          )
                        : const LinearGradient(
                            colors: [Color(0xFF1A56FF), Color(0xFF0038E0)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                    color: !widget.enabled ? const Color(0xFF94A3B8) : null,
                    border: Border.all(
                      color: Colors.white,
                      width: 3.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: widget.isRecording
                            ? const Color(0xFFDC2626).withValues(alpha: 0.40)
                            : const Color(0xFF1A56FF).withValues(alpha: 0.35),
                        blurRadius: widget.isRecording ? 24 : 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Circular Beat Pills Meter (6 Harakat Tajwid Ring)
                      if (widget.isRecording && !_cancelArmed)
                        Positioned.fill(
                          child: Padding(
                            padding: const EdgeInsets.all(5.0),
                            child: CustomPaint(
                              painter: _CircularBeatPillPainter(
                                elapsedMs: _beatElapsedMs,
                              ),
                            ),
                          ),
                        ),
                      Icon(
                        _cancelArmed
                            ? Icons.close_rounded
                            : widget.isRecording
                            ? Icons.mic_rounded
                            : Icons.mic_none_rounded,
                        size: 38,
                        color: Colors.white,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (_cancelArmed) ...[
              const SizedBox(height: AppSpacing.sm),
              const Text(
                'Lepas untuk batalkan',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFFEA580C),
                ),
              ),
            ] else if (widget.isRecording) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                _getBeatLabel(_beatElapsedMs),
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF1E3A8A),
                  letterSpacing: -0.2,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _getBeatLabel(int ms) {
    final harakat = (ms / 300.0).clamp(0.0, 6.0);
    if (harakat < 1.0) return '1 Harakat (Pendek)';
    if (harakat < 2.5) return '2 Harakat (Mad Asli)';
    if (harakat < 4.5) return '4 Harakat (Mad Jaiz/Wajib)';
    return '6 Harakat (Mad Lazim)';
  }
}

/// Custom painter for 6 circular tajweed beat pills
class _CircularBeatPillPainter extends CustomPainter {
  _CircularBeatPillPainter({required this.elapsedMs});

  final int elapsedMs;

  @override
  void paint(Canvas canvas, Size size) {
    const totalPills = 6;
    const sweepAngle = (2 * math.pi) / totalPills;
    const pillSweep = sweepAngle * 0.72;
    final radius = size.width / 2;
    final center = Offset(radius, radius);

    // 1 Harakat ≈ 300 ms
    final activeHarakat = (elapsedMs / 300.0).clamp(0.0, 6.0);

    for (var i = 0; i < totalPills; i++) {
      // Start from top (-pi / 2)
      final startAngle = -math.pi / 2 + (i * sweepAngle) + (sweepAngle - pillSweep) / 2;
      final isActive = (i + 1) <= activeHarakat;
      final isNext = i < activeHarakat && (i + 1) > activeHarakat;

      Color pillColor;
      if (isActive) {
        if (i < 2) {
          pillColor = const Color(0xFF38BDF8); // 2 Harakat (Cyan / Mad Asli)
        } else if (i < 4) {
          pillColor = const Color(0xFF34D399); // 4 Harakat (Emerald / Mad Wajib)
        } else {
          pillColor = const Color(0xFFFBBF24); // 6 Harakat (Gold / Mad Lazim)
        }
      } else if (isNext) {
        pillColor = Colors.white.withValues(alpha: 0.65);
      } else {
        pillColor = Colors.white.withValues(alpha: 0.22);
      }

      final paint = Paint()
        ..color = pillColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = isActive ? 5.0 : 3.5
        ..strokeCap = StrokeCap.round;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius - 3),
        startAngle,
        pillSweep,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CircularBeatPillPainter oldDelegate) {
    return oldDelegate.elapsedMs != elapsedMs;
  }
}
