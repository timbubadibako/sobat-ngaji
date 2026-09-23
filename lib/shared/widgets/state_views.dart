import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../core/errors/app_failure.dart';
import 'shimmer_skeleton.dart';

/// Content-shaped fallback used while async screens resolve their data.
class LoadingState extends StatelessWidget {
  const LoadingState({this.message, super.key});

  final String? message;

  @override
  Widget build(BuildContext context) {
    return ShimmerSkeleton(
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          const SkeletonBox(width: 156, height: 30),
          const SizedBox(height: AppSpacing.xs),
          if (message != null) const SkeletonBox(width: 220),
          const SizedBox(height: AppSpacing.md),
          const SkeletonBox(height: 190, radius: AppRadius.hero),
          const SizedBox(height: AppSpacing.md),
          const SkeletonBox(height: 112, radius: AppRadius.card),
          const SizedBox(height: AppSpacing.md),
          const SkeletonBox(height: 112, radius: AppRadius.card),
        ],
      ),
    );
  }
}

/// Compact non-circular progress for async buttons and audio actions.
class LoadingBars extends StatefulWidget {
  const LoadingBars({this.color, this.height = 18, this.width = 30, super.key});

  final Color? color;
  final double height;
  final double width;

  @override
  State<LoadingBars> createState() => _LoadingBarsState();
}

class _LoadingBarsState extends State<LoadingBars>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(duration: AppMotion.slow * 2, vsync: this)
      ..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final color = widget.color ?? Theme.of(context).colorScheme.onPrimary;

    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: List.generate(4, (index) {
            final phase = (_controller.value + index * 0.16) % 1;
            final wave = reduceMotion
                ? 0.45
                : (1 - (phase * 2 - 1).abs()).clamp(0.25, 1.0);
            return Container(
              width: 4,
              height: 5 + (widget.height - 5) * wave,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
            );
          }),
        ),
      ),
    );
  }
}

/// Neutral empty placeholder with an optional refresh action.
class EmptyState extends StatelessWidget {
  const EmptyState({
    required this.title,
    this.message,
    this.icon = Icons.inbox_outlined,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  final String title;
  final String? message;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 44, color: AppColors.teal),
            const SizedBox(height: AppSpacing.sm),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            if (message != null) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                message!,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: AppSpacing.md),
              FilledButton.tonal(
                onPressed: onAction,
                child: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Calm error view that never blames the user and always offers a next action.
class ErrorStateView extends StatelessWidget {
  const ErrorStateView({
    required this.error,
    this.onRetry,
    this.retryLabel = 'Coba lagi',
    super.key,
  });

  final Object? error;
  final VoidCallback? onRetry;
  final String retryLabel;

  @override
  Widget build(BuildContext context) {
    final failure = error;
    final message = failure is AppFailure
        ? failure.message
        : 'Terjadi kendala sesaat. Coba lagi ya.';

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_outlined,
              size: 44,
              color: AppColors.warning,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            if (onRetry != null) ...[
              const SizedBox(height: AppSpacing.md),
              FilledButton.tonalIcon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: Text(retryLabel),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
