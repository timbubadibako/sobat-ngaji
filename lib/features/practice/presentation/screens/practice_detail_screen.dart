import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../../../../shared/widgets/aqua_screen_scaffold.dart';
import '../../../../shared/widgets/smooth_content_transition.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../local_asr/presentation/local_model_controller.dart';
import '../../../recording/presentation/controllers/recording_controller.dart';
import '../controllers/practice_controller.dart';
import '../controllers/reference_audio_controller.dart';
import '../widgets/ayah_card.dart';
import '../widgets/reference_audio_card.dart';

/// Practice detail screen with Neo-Glassy style, smooth animations, and tablet layout.
class PracticeDetailScreen extends ConsumerStatefulWidget {
  const PracticeDetailScreen({required this.practiceId, super.key});

  final String practiceId;

  @override
  ConsumerState<PracticeDetailScreen> createState() =>
      _PracticeDetailScreenState();
}

class _PracticeDetailScreenState extends ConsumerState<PracticeDetailScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _staggerController;

  @override
  void initState() {
    super.initState();
    _staggerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..forward();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      unawaited(ref.read(localModelControllerProvider.notifier).prepare());
      final controller = ref.read(recordingControllerProvider.notifier);
      await Future.wait([
        controller.prepare(widget.practiceId),
        controller.preflightMicrophone(),
      ]);
    });
  }

  @override
  void dispose() {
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
    final audioState = ref.watch(referenceAudioControllerProvider);
    final isWideTablet = MediaQuery.sizeOf(context).width >= 840;

    return AquaScreenScaffold(
      child: SmoothContentTransition(
        child: itemState.when(
          loading: () => const LoadingState(message: 'Membuka latihan...'),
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
                    onTap: () => context.go('/practice'),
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
                          item.surahName,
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
                          'Sesi Talaqqi • Ayat ${item.ayahLabel}',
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
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.timer_outlined,
                          size: 13,
                          color: Color(0xFF1A56FF),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${item.estimatedMinutes} Menit',
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1A56FF),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );

            // Left Module: Ayah Card
            final ayahModule = _staggeredItem(
              start: 0.15,
              end: 0.50,
              slideY: 18.0,
              child: AyahCard(item: item),
            );

            // Right Modules: Reference Audio + Focus + CTA Button
            final actionModules = [
              _staggeredItem(
                start: 0.28,
                end: 0.65,
                slideY: 18.0,
                child: ReferenceAudioCard(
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
              ),
              const SizedBox(height: AppSpacing.md),
              _staggeredItem(
                start: 0.38,
                end: 0.75,
                slideY: 18.0,
                child: _PracticeFocusCard(
                  focus: item.focus,
                  estimatedMinutes: item.estimatedMinutes,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              _staggeredItem(
                start: 0.48,
                end: 0.90,
                slideY: 20.0,
                child: SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton.icon(
                    onPressed: () async {
                      await ref
                          .read(referenceAudioControllerProvider.notifier)
                          .stop();
                      if (context.mounted) {
                        context.go('/recording/${item.id}');
                      }
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF1A56FF),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      elevation: 0,
                    ),
                    icon: const Icon(Icons.mic_rounded, size: 20),
                    label: const Text(
                      'Lanjut ke rekaman',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
            ];

            return ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.md,
                400.0, // Floating dock / bottom clearance
              ),
              children: [
                headerWidget,
                const SizedBox(height: AppSpacing.md),

                if (isWideTablet)
                  // Tablet Layout (>=840): 2-Column Balanced Grid
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 12,
                        child: ayahModule,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        flex: 10,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: actionModules,
                        ),
                      ),
                    ],
                  )
                else ...[
                  // Mobile (<840): Single Column
                  ayahModule,
                  const SizedBox(height: AppSpacing.md),
                  ...actionModules,
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _PracticeFocusCard extends StatelessWidget {
  const _PracticeFocusCard({
    required this.focus,
    required this.estimatedMinutes,
  });

  final String focus;
  final int estimatedMinutes;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(15),
        child: Stack(
          children: [
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: 3.5,
              child: const ColoredBox(color: Color(0xFF1A56FF)),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.hearing_rounded,
                      color: Color(0xFF1A56FF),
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Fokus latihan',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Dengarkan $focus pada audio referensi, lalu tirukan dengan tempo stabil.',
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF334155),
                            height: 1.45,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(
                              Icons.schedule_rounded,
                              size: 14,
                              color: Color(0xFF64748B),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Sekitar $estimatedMinutes menit',
                              style: const TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
