import 'package:flutter/material.dart';

import '../../../../app/theme.dart';

/// Reusable ultra-lightweight ambient glow background without off-screen GPU blur filters.
class NeoGlassyAmbientBackground extends StatelessWidget {
  const NeoGlassyAmbientBackground({super.key});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // Base Clean Airy Background
        const ColoredBox(color: Color(0xFFF1F5F9)),

        // 1. Top Right Sky-Cobalt Orb (Multi-stop smooth radial fade)
        Positioned(
          top: -100,
          right: -100,
          width: 440,
          height: 440,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    const Color(0xFF38BDF8).withValues(alpha: 0.38),
                    const Color(0xFF1A56FF).withValues(alpha: 0.16),
                    const Color(0xFF38BDF8).withValues(alpha: 0.05),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.40, 0.70, 1.0],
                ),
              ),
            ),
          ),
        ),

        // 2. Center Left Pistachio Orb (Multi-stop smooth radial fade)
        Positioned(
          top: 240,
          left: -120,
          width: 420,
          height: 420,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.pistachio.withValues(alpha: 0.32),
                    const Color(0xFF38BDF8).withValues(alpha: 0.12),
                    const Color(0xFFBAE6FD).withValues(alpha: 0.04),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.38, 0.68, 1.0],
                ),
              ),
            ),
          ),
        ),

        // 3. Bottom Right Violet Orb (Multi-stop smooth radial fade)
        Positioned(
          bottom: -80,
          right: -60,
          width: 380,
          height: 380,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    const Color(0xFF818CF8).withValues(alpha: 0.22),
                    const Color(0xFF38BDF8).withValues(alpha: 0.08),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.45, 1.0],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
