import 'package:flutter/material.dart';

import '../../../../app/theme.dart';

/// Microphone-level waveform driven by normalized recorder amplitude.
class Waveform extends StatelessWidget {
  const Waveform({
    required this.active,
    required this.amplitude,
    required this.spectrum,
    super.key,
  });

  final bool active;
  final double amplitude;
  final List<double> spectrum;

  static const _heights = [18.0, 34.0, 22.0, 44.0, 28.0, 40.0, 20.0, 48.0];

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: active
          ? 'Level mikrofon ${(amplitude * 100).round()} persen'
          : 'Mikrofon tidak aktif',
      child: ExcludeSemantics(
        child: SizedBox(
          height: 54,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var index = 0; index < _heights.length; index++)
                AnimatedContainer(
                  duration: AppMotion.fast,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: 6,
                  height: active ? _barHeight(index) : 14,
                  decoration: BoxDecoration(
                    color: active ? AppColors.cyan : AppColors.surfaceMuted,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  double _barHeight(int index) {
    final level = index < spectrum.length ? spectrum[index] : amplitude;
    return 8 + ((_heights[index] - 8) * level.clamp(0.0, 1.0));
  }
}
