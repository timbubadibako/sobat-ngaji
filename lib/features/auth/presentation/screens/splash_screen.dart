import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../../../../shared/widgets/neo_glassy_ambient_background.dart';
import '../controllers/auth_controller.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  ProviderSubscription<AsyncValue<Object?>>? _authSubscription;
  bool _navigationStarted = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion) {
      _controller.value = 1.0;
    } else if (!_controller.isAnimating && _controller.value == 0.0) {
      _controller.forward();
    }
  }

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );

    _controller.addStatusListener(_handleAnimationStatus);

    _authSubscription = ref.listenManual<AsyncValue<Object?>>(
      authControllerProvider,
      (previous, next) {
        if (!mounted || _navigationStarted || _controller.value < 0.92) {
          return;
        }

        next.whenOrNull(
          data: (session) {
            _navigationStarted = true;
            context.go(session == null ? '/login' : '/home');
          },
          error: (_, _) {
            _navigationStarted = true;
            context.go('/login');
          },
        );
      },
      fireImmediately: true,
    );
  }

  void _handleAnimationStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || !mounted || _navigationStarted) {
      return;
    }

    final authState = ref.read(authControllerProvider);
    authState.when(
      loading: () {},
      error: (_, _) {
        _navigationStarted = true;
        context.go('/login');
      },
      data: (session) {
        _navigationStarted = true;
        context.go(session == null ? '/login' : '/home');
      },
    );
  }

  @override
  void dispose() {
    _authSubscription?.close();
    _controller
      ..removeStatusListener(_handleAnimationStatus)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 0. Shared Ambient Background (Static Orbs)
          const Positioned.fill(child: NeoGlassyAmbientBackground()),

          // 1. Fullscreen Ambient Light Flood (Diffused glow aura without circle borders)
          AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final expand = _interval(_controller.value, 0.35, 0.92, Curves.easeInOutCubic);
              final opacity = _interval(_controller.value, 0.05, 0.40, Curves.easeOutCubic) *
                  (1 - _interval(_controller.value, 0.92, 1.0, Curves.easeOut));

              return Opacity(
                opacity: opacity.clamp(0.0, 1.0),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        const Color(0xFF38BDF8).withValues(alpha: 0.15 + (expand * 0.10)),
                        const Color(0xFF1A56FF).withValues(alpha: 0.12 + (expand * 0.16)),
                        const Color(0xFF38BDF8).withValues(alpha: 0.06),
                      ],
                      stops: const [0.0, 0.50, 1.0],
                    ),
                  ),
                ),
              );
            },
          ),

          // 2. Audio Spectrum Waveform (Electric Blue Glow)
          ExcludeSemantics(
            child: RepaintBoundary(
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, _) {
                  return CustomPaint(
                    key: const ValueKey('spectrum-wave'),
                    painter: _BlueSpectrumPainter(progress: _controller.value),
                  );
                },
              ),
            ),
          ),

          // 3. Bottom: "Sobat Ngaji" & Version Number Center-Aligned
          Positioned(
            left: 0,
            right: 0,
            bottom: 36,
            child: SafeArea(
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, child) {
                  final opacity =
                      _interval(_controller.value, 0.08, 0.32, Curves.easeOutCubic) *
                      (1 - _interval(_controller.value, 0.74, 0.96, Curves.easeInCubic));
                  return Opacity(
                    opacity: opacity.clamp(0.0, 1.0),
                    child: child,
                  );
                },
                child: const _SplashFooterVersion(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Subtle and minimal branding at the bottom of the splash screen.
class _SplashFooterVersion extends StatelessWidget {
  const _SplashFooterVersion();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Sobat Ngaji Versi 1.0.0',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Sobat Ngaji',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.3,
                ),
          ),
          const SizedBox(height: 2),
          Text(
            'Versi 1.0.0',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: AppColors.mutedText,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.6,
                ),
          ),
        ],
      ),
    );
  }
}

/// Waveform in glowing Electric Blue and Sky Cyan.
class _BlueSpectrumPainter extends CustomPainter {
  const _BlueSpectrumPainter({required this.progress});

  static const _barCount = 24;
  static const _barWidth = 6.0;
  static const _barGap = 4.0;
  static const _baseHeights = <double>[
    15, 27, 19, 38, 24, 44, 17, 31, 42, 22, 35, 48,
    39, 21, 45, 25, 16, 34, 23, 40, 20, 30, 14, 26,
  ];

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final enter = _interval(progress, 0, 0.15, Curves.easeOutCubic);
    final exitFade = _interval(progress, 0.68, 0.92, Curves.easeInOutCubic);
    final waveformTime = _interval(progress, 0.10, 0.85, Curves.linear);

    // Subtle breathing scale (1.0 -> 1.15 max)
    final zoomCurve = _interval(progress, 0.38, 0.88, Curves.easeInOutCubic);
    final scale = 1.0 + (zoomCurve * 0.15);

    final totalWidth = (_barCount * _barWidth) + ((_barCount - 1) * _barGap);
    final startX = (size.width - totalWidth) / 2;
    final center = Offset(size.width / 2, size.height / 2);

    final currentAlpha = (enter * (1.0 - exitFade)).clamp(0.0, 1.0);
    if (currentAlpha <= 0) return;

    // Glowing Electric Cobalt & Sky Blue
    final primaryColor = const Color(0xFF1A56FF).withValues(alpha: currentAlpha);
    final glowColor = const Color(0xFF38BDF8).withValues(alpha: currentAlpha * 0.75);

    final barPaint = Paint()..color = primaryColor;
    final glowPaint = Paint()
      ..color = glowColor
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(scale);
    canvas.translate(-center.dx, -center.dy);

    for (var index = 0; index < _barCount; index++) {
      final phase = (waveformTime * math.pi * 4) - (index * 0.48);
      final pulseAmount = 0.32;
      final pulse =
          1 - pulseAmount + (pulseAmount * ((math.sin(phase) + 1) / 2));
      final height = math.max(8.0, _baseHeights[index] * pulse);
      final left = startX + (index * (_barWidth + _barGap));

      final rect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(left + (_barWidth / 2), center.dy),
          width: _barWidth,
          height: height,
        ),
        const Radius.circular(_barWidth / 2),
      );

      // Outer glow layer
      canvas.drawRRect(rect, glowPaint);
      // Solid inner electric bar
      canvas.drawRRect(rect, barPaint);
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(_BlueSpectrumPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

double _interval(double value, double begin, double end, Curve curve) {
  if (value <= begin) {
    return 0;
  }
  if (value >= end) {
    return 1;
  }
  return curve.transform((value - begin) / (end - begin));
}
