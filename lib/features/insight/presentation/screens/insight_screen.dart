import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../shared/widgets/aqua_screen_scaffold.dart';
import '../../../../shared/widgets/shimmer_skeleton.dart';
import '../../../../shared/widgets/smooth_content_transition.dart';
import '../../../../shared/widgets/state_views.dart';
import '../controllers/insight_controller.dart';
import '../widgets/letter_articulation_map_card.dart';
import '../widgets/reading_activity_heatmap.dart';
import '../widgets/smart_suggestion_card.dart';
import '../widgets/weekly_report_card.dart';
import '../widgets/weekly_trend_chart.dart';

/// Weekly insight screen with Neo-Glassy layout adaptive for mobile and tablet.
class InsightScreen extends ConsumerStatefulWidget {
  const InsightScreen({super.key});

  @override
  ConsumerState<InsightScreen> createState() => _InsightScreenState();
}

class _InsightScreenState extends ConsumerState<InsightScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _staggerController;

  @override
  void initState() {
    super.initState();
    _staggerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..forward();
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
    final state = ref.watch(insightControllerProvider);
    final isWideTablet = MediaQuery.sizeOf(context).width >= 840;

    return AquaScreenScaffold(
      child: SmoothContentTransition(
        child: state.when(
          loading: () => const _InsightSkeleton(),
          error: (error, _) => ErrorStateView(
            error: error,
            onRetry: () =>
                ref.read(insightControllerProvider.notifier).refresh(),
          ),
          data: (insight) {
            // Header: Rapor Talaqqi + Chip Pekan Ini
            final headerWidget = _staggeredItem(
              start: 0.00,
              end: 0.35,
              slideY: -14.0,
              child: Padding(
                padding: const EdgeInsets.only(top: 4, bottom: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Rapor Talaqqi',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F172A),
                              letterSpacing: -0.5,
                            ),
                          ),
                          SizedBox(height: 3),
                          Text(
                            'Evaluasi artikulasi makhraj & ritme tilawah',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF64748B),
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF0F172A).withValues(alpha: 0.04),
                            blurRadius: 4,
                          ),
                        ],
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.calendar_today_outlined,
                            size: 13,
                            color: Color(0xFF0F172A),
                          ),
                          SizedBox(width: 6),
                          Text(
                            'Pekan Ini',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );

            // Left Column Modules: Fokus Perbaikan & Peta 29 Huruf
            final leftColumnModules = [
              _staggeredItem(
                start: 0.15,
                end: 0.45,
                slideY: 18.0,
                child: SmartSuggestionCard(
                  recommendation: insight.recommendation,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              _staggeredItem(
                start: 0.25,
                end: 0.60,
                slideY: 20.0,
                child: LetterArticulationMapCard(
                  masteryList: insight.letterMastery,
                  focusLetter: insight.focusLetter,
                ),
              ),
            ];

            // Right Column Modules: 3-Metrik, Tren Mingguan, Konsistensi Tilawah
            final rightColumnModules = [
              _staggeredItem(
                start: 0.32,
                end: 0.65,
                slideY: 18.0,
                child: WeeklyReportCard(insight: insight),
              ),
              const SizedBox(height: AppSpacing.md),
              _staggeredItem(
                start: 0.42,
                end: 0.75,
                slideX: 14.0,
                slideY: 0.0,
                child: WeeklyTrendChart(values: insight.trend),
              ),
              const SizedBox(height: AppSpacing.md),
              _staggeredItem(
                start: 0.52,
                end: 0.85,
                slideX: -14.0,
                slideY: 0.0,
                child: ReadingActivityHeatmap(days: insight.activityDays),
              ),
            ];

            return ListView(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.md,
                isWideTablet ? 40.0 : 108.0, // Clean clearance for floating bottom dock
              ),
              children: [
                headerWidget,
                const SizedBox(height: AppSpacing.sm),

                if (isWideTablet)
                  // Tablet Layout (Portrait >=720 & Landscape >=1024): 2-Column Balanced Grid
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 11,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: leftColumnModules,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        flex: 10,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: rightColumnModules,
                        ),
                      ),
                    ],
                  )
                else ...[
                  // Mobile Layout (<720): Clean Single Column Sequence
                  ...leftColumnModules,
                  const SizedBox(height: AppSpacing.md),
                  ...rightColumnModules,
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _InsightSkeleton extends StatelessWidget {
  const _InsightSkeleton();

  @override
  Widget build(BuildContext context) {
    return ShimmerSkeleton(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.md,
          400.0,
        ),
        children: [
          Container(
            height: 32,
            width: 180,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Container(
            height: 160,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Container(
            height: 280,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ],
      ),
    );
  }
}
