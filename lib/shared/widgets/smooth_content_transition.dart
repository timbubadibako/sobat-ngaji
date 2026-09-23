import 'package:flutter/material.dart';

import '../../app/theme.dart';

/// Softens async content replacement without changing screen layout ownership.
class SmoothContentTransition extends StatelessWidget {
  const SmoothContentTransition({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return AnimatedSwitcher(
      duration: reduceMotion ? Duration.zero : AppMotion.slow,
      reverseDuration: reduceMotion ? Duration.zero : AppMotion.slow,
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeOut,
      transitionBuilder: (child, animation) {
        final offset = Tween<Offset>(
          begin: const Offset(0, 0.015),
          end: Offset.zero,
        ).animate(animation);

        return FadeTransition(
          opacity: animation,
          child: SlideTransition(position: offset, child: child),
        );
      },
      child: KeyedSubtree(key: ValueKey<Type>(child.runtimeType), child: child),
    );
  }
}
