import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../../../../core/config/app_config.dart';
import '../../domain/entities/auth_session.dart';
import '../controllers/auth_controller.dart';

const _splashDuration = Duration(milliseconds: 2400);
const _reducedMotionDuration = Duration(milliseconds: 280);

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  ProviderSubscription<AsyncValue<AuthSession?>>? _authSubscription;
  bool _animationStarted = false;
  bool _animationCompleted = false;
  bool _navigationStarted = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(duration: _splashDuration, vsync: this)
      ..addStatusListener(_handleAnimationStatus);
    _authSubscription = ref.listenManual<AsyncValue<AuthSession?>>(
      authControllerProvider,
      (_, _) => _tryNavigate(),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_animationStarted) {
      return;
    }
    _animationStarted = true;

    if (AppConfig.splashBypassEnabled) {
      _controller.value = 1;
      _animationCompleted = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _tryNavigate());
      return;
    }

    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    _controller.animateTo(
      1,
      duration: reduceMotion ? _reducedMotionDuration : _splashDuration,
      curve: Curves.linear,
    );
  }

  void _handleAnimationStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed) {
      return;
    }
    _animationCompleted = true;
    _tryNavigate();
  }

  void _tryNavigate() {
    if (!_animationCompleted || _navigationStarted || !mounted) {
      return;
    }

    if (AppConfig.authBypassEnabled) {
      _navigationStarted = true;
      context.go('/home');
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
      backgroundColor: AppColors.navy,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.deepNavy, AppColors.navy2, AppColors.teal],
            stops: [0, 0.58, 1],
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            ExcludeSemantics(
              child: RepaintBoundary(
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (context, _) {
                    return CustomPaint(
                      key: const ValueKey('spectrum-wave'),
                      painter: _SpectrumPainter(progress: _controller.value),
                    );
                  },
                ),
              ),
            ),
            Center(
              child: AnimatedBuilder(
                animation: _controller,
                child: const _BrandLockup(),
                builder: (context, child) {
                  final opacity =
                      1 -
                      _interval(
                        _controller.value,
                        0.40,
                        0.66,
                        Curves.easeInCubic,
                      );
                  return Opacity(
                    opacity: opacity.clamp(0, 1),
                    child: Transform.translate(
                      offset: Offset(0, 76 + (12 * (1 - opacity))),
                      child: child,
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BrandLockup extends StatelessWidget {
  const _BrandLockup();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Sobat Ngaji. Mempersiapkan latihan.',
      child: ExcludeSemantics(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Sobat Ngaji',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: AppColors.surfaceElevated,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Mempersiapkan latihan...',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: AppColors.line,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SpectrumPainter extends CustomPainter {
  const _SpectrumPainter({required this.progress});

  static const _barCount = 24;
  static const _focusIndex = 11;
  static const _barWidth = 6.0;
  static const _barGap = 4.0;
  static const _baseHeights = <double>[
    15,
    27,
    19,
    38,
    24,
    44,
    17,
    31,
    42,
    22,
    35,
    48,
    39,
    21,
    45,
    25,
    16,
    34,
    23,
    40,
    20,
    30,
    14,
    26,
  ];

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final enter = _interval(progress, 0, 0.125, Curves.easeOutCubic);
    final zoom = _interval(progress, 0.42, 0.90, Curves.easeInOutCubic);
    final finish = _interval(progress, 0.90, 1, Curves.easeOutCubic);
    final waveformTime = _interval(progress, 0.125, 0.82, Curves.linear);
    final pulseFade = _interval(progress, 0.44, 0.78, Curves.easeOutCubic);
    final targetScale =
        math.max(
          size.width / _barWidth,
          size.height / _baseHeights[_focusIndex],
        ) *
        1.24;
    final scale = math.exp(math.log(targetScale) * zoom);
    final totalWidth = (_barCount * _barWidth) + ((_barCount - 1) * _barGap);
    final startX = (size.width - totalWidth) / 2;
    final focusCenterX =
        startX + (_focusIndex * (_barWidth + _barGap)) + (_barWidth / 2);
    final center = Offset(size.width / 2, size.height / 2);
    final paint = Paint()..color = AppColors.surface.withValues(alpha: enter);

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(scale);
    canvas.translate(-focusCenterX, -center.dy);

    for (var index = 0; index < _barCount; index++) {
      final phase = (waveformTime * math.pi * 4) - (index * 0.48);
      final pulseAmount = 0.28 * (1 - pulseFade);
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
      canvas.drawRRect(rect, paint);
    }
    canvas.restore();

    if (finish > 0) {
      canvas.drawRect(
        Offset.zero & size,
        Paint()..color = AppColors.surface.withValues(alpha: finish),
      );
    }
  }

  @override
  bool shouldRepaint(_SpectrumPainter oldDelegate) {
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
