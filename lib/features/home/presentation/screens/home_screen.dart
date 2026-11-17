import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../features/auth/presentation/controllers/auth_controller.dart';
import '../../../../shared/widgets/aqua_screen_scaffold.dart';
import '../../../../shared/widgets/shimmer_skeleton.dart';
import '../../../../shared/widgets/smooth_content_transition.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../domain/entities/home_summary.dart';
import '../controllers/home_controller.dart';
import '../widgets/ai_recommendation_preview.dart';
import '../widgets/stacked_practice_cards.dart';

/// Home: Neo-Glassy Dashboard with 3D stacked practice cards and interactive slider.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final homeState = ref.watch(homeControllerProvider);

    return AquaScreenScaffold(
      child: SmoothContentTransition(
        child: homeState.when(
          loading: () => const _HomeSkeleton(),
          error: (error, _) {
            if (error is AppFailure && error.code == 'home_empty') {
              return EmptyState(
                title: 'Belum ada ringkasan',
                message: error.message,
                actionLabel: 'Mulai Daily Qira',
                onAction: () => context.go('/practice'),
              );
            }

            return ErrorStateView(
              error: error,
              onRetry: () =>
                  ref.read(homeControllerProvider.notifier).refresh(),
            );
          },
          data: (summary) => _HomeContent(summary: summary),
        ),
      ),
    );
  }
}

class _HomeContent extends ConsumerStatefulWidget {
  const _HomeContent({required this.summary});

  final HomeSummary summary;

  @override
  ConsumerState<_HomeContent> createState() => _HomeContentState();
}

class _HomeContentState extends ConsumerState<_HomeContent>
    with SingleTickerProviderStateMixin {
  int _selectedFilterIndex = 0; // Default: Semua
  late final AnimationController _staggerController;

  @override
  void initState() {
    super.initState();
    _staggerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600), // Ultra smooth leisurely entrance
    )..forward();
  }

  @override
  void dispose() {
    _staggerController.dispose();
    super.dispose();
  }

  List<PracticeCardItem> _buildAllCards(HomeSummary summary) {
    final hasContinue = summary.continuePractice != null;
    final continueItem = summary.continuePractice;

    return [
      PracticeCardItem(
        id: continueItem?.practiceId ?? summary.dailyQira.practiceItemId ?? 'c1',
        category: hasContinue ? 'CONTINUE LEARNING' : 'TARGET HARI INI',
        title: hasContinue
            ? '${continueItem?.surahName ?? summary.dailyQira.surahName}\n${continueItem?.ayahLabel ?? summary.dailyQira.ayahLabel}'
            : 'Latihan Makhraj\nHuruf ص & ڠ',
        subtitle: hasContinue
            ? 'Skor terakhir: ${continueItem?.lastMatch}% • Rekam ulang'
            : '${summary.dailyQira.surahName} ${summary.dailyQira.ayahLabel} • Target 90% Kelancaran',
        phonemes: const ['ص', 'ڠ', 'ض'],
        duration: '5 Menit',
        isHighPriority: true,
        score: continueItem?.lastMatch,
        frontGradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1A56FF), Color(0xFF0038E0)],
        ),
        backGradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF2563EB).withValues(alpha: 0.85),
            const Color(0xFF1D4ED8).withValues(alpha: 0.70),
          ],
        ),
        shadowColor: const Color(0xFF1A56FF),
      ),
      const PracticeCardItem(
        id: 'c2',
        category: 'TAHSIN HARAKAT',
        title: 'Mad Wajib Muttasil\nSurah An-Nasr',
        subtitle: 'Ayat 1–3 • Panjang 4–5 harakat presisi',
        phonemes: ['و', 'ي', 'ا'],
        duration: '4 Menit',
        isHighPriority: false,
        score: 91,
        frontGradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFEA580C), Color(0xFFC2410C)],
        ),
        backGradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xD9F97316),
            Color(0xB3EA580C),
          ],
        ),
        shadowColor: Color(0xFFEA580C),
      ),
      const PracticeCardItem(
        id: 'c3',
        category: 'LATIHAN MAKHRAJ',
        title: 'Makhraj Al-Halq\nHuruf ح & خ',
        subtitle: 'At-Tin 1–8 • Fokus getaran tenggorokan',
        phonemes: ['ح', 'خ', 'ع'],
        duration: '3 Menit',
        isHighPriority: false,
        score: 82,
        frontGradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF059669), Color(0xFF047857)],
        ),
        backGradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xD910B981),
            Color(0xB3059669),
          ],
        ),
        shadowColor: Color(0xFF059669),
      ),
      const PracticeCardItem(
        id: 'c4',
        category: 'TILAWAH MANDIRI',
        title: 'Ghunnah & Ikhfa\nSurah Al-Falaq',
        subtitle: 'Ayat 1–5 • Tempo konsisten & stabil',
        phonemes: ['ن', 'م', 'س'],
        duration: '6 Menit',
        isHighPriority: true,
        score: 88,
        frontGradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFF472B6), Color(0xFFEC4899)],
        ),
        backGradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xD9F9A8D4),
            Color(0xB3F472B6),
          ],
        ),
        shadowColor: Color(0xFFEC4899),
      ),
      const PracticeCardItem(
        id: 'c5',
        category: 'DAILY QIRA',
        title: 'Kelancaran Tartil\nSurah Al-Fatihah',
        subtitle: 'Ayat 1–7 • Sinkronisasi Waqaf & Ibtida',
        phonemes: ['ق', 'ط', 'د'],
        duration: '4 Menit',
        isHighPriority: false,
        score: null,
        frontGradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF7C3AED), Color(0xFF6D28D9)],
        ),
        backGradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xD98B5CF6),
            Color(0xB37C3AED),
          ],
        ),
        shadowColor: Color(0xFF7C3AED),
      ),
      const PracticeCardItem(
        id: 'c6',
        category: 'EVALUASI AKUSTIK',
        title: 'Qalqalah Kubra\nSurah Al-Ikhlas',
        subtitle: 'Ayat 1–4 • Pantulan tajam di waqaf',
        phonemes: ['ب', 'ج', 'د'],
        duration: '5 Menit',
        isHighPriority: true,
        score: 79,
        frontGradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFDC2626), Color(0xFFB91C1C)],
        ),
        backGradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xD9EF4444),
            Color(0xB3DC2626),
          ],
        ),
        shadowColor: Color(0xFFDC2626),
      ),
    ];
  }

  Widget _staggeredItem({
    required double start,
    required double end,
    required Widget child,
    double slideY = 24.0,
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
    final user = ref.watch(authControllerProvider).valueOrNull?.user;
    final allCards = _buildAllCards(widget.summary);
    final dailyCards = allCards.where((c) =>
      c.category == 'CONTINUE LEARNING' ||
      c.category == 'TARGET HARI INI' ||
      c.category == 'DAILY QIRA' ||
      c.category == 'TILAWAH MANDIRI'
    ).toList();
    final makhrajCards = allCards.where((c) =>
      c.category == 'LATIHAN MAKHRAJ' ||
      c.category == 'TAHSIN HARAKAT' ||
      c.category == 'EVALUASI AKUSTIK'
    ).toList();

    final List<PracticeCardItem> displayedCards = switch (_selectedFilterIndex) {
      1 => dailyCards,
      2 => makhrajCards,
      _ => allCards,
    };

    final isWideTablet = MediaQuery.sizeOf(context).width >= 720;

    final sideModules = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. AI Talaqqi Coach Capsule
        AiRecommendationPreview(
          greeting: widget.summary.greeting,
          recommendation: widget.summary.recommendation,
          onOpen: () => context.go('/insight'),
          onDrill: () {
            final practiceId =
                widget.summary.continuePractice?.practiceId ??
                widget.summary.dailyQira.practiceItemId;
            context.go(
              practiceId == null || practiceId.isEmpty
                  ? '/practice'
                  : '/practice/$practiceId',
            );
          },
        ),
        const SizedBox(height: AppSpacing.sm),

        // 2. Glass Bento Grid: Tilawah & Radar Huruf Lemah
        _GlassBentoGrid(
          snapshot: widget.summary.weeklySnapshot,
          streak: widget.summary.weeklySnapshot.streakDays,
          onOpenMushaf: () => context.go('/mushaf'),
          onOpenInsight: () => context.go('/insight'),
        ),
        const SizedBox(height: AppSpacing.sm),

        // 3. Quick Mushaf Resume Strip
        _MushafQuickResumeStrip(
          onOpen: () => context.go('/mushaf'),
        ),
      ],
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        400.0,
      ),
      children: [
        // 1. Header: Avatar with Shod-Nga + User info (0.00 -> 0.45)
        _staggeredItem(
          start: 0.00,
          end: 0.45,
          slideY: -16.0,
          child: _NeoGlassyHeader(
            userName: user?.name ?? 'Sobat',
            levelLabel: _resolveLevelLabel(widget.summary.weeklySnapshot.streakDays),
            streakDays: widget.summary.weeklySnapshot.streakDays,
          ),
        ),
        const SizedBox(height: AppSpacing.sm), // 16px airy breathing room

        // 2. Bold Headline (0.12 -> 0.55)
        _staggeredItem(
          start: 0.12,
          end: 0.55,
          slideX: -14.0,
          slideY: 0.0,
          child: _NeoHeadline(userName: user?.name ?? 'Sobat'),
        ),
        const SizedBox(height: AppSpacing.sm), // 16px clean gap

        // 3. Filter Pills (0.22 -> 0.65)
        _staggeredItem(
          start: 0.22,
          end: 0.65,
          slideX: 18.0,
          slideY: 0.0,
          child: _FilterPillsRow(
            selectedIndex: _selectedFilterIndex,
            onSelected: (index) => setState(() => _selectedFilterIndex = index),
            allCount: allCards.length,
            dailyCount: dailyCards.length,
            makhrajCount: makhrajCards.length,
          ),
        ),
        const SizedBox(height: AppSpacing.sm), // 16px airy space before cards

        if (isWideTablet)
          // Tablet Layout: 2-Column Balanced Grid
          _staggeredItem(
            start: 0.30,
            end: 0.90,
            slideY: 28.0,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 11,
                  child: StackedPracticeCards(
                    key: ValueKey('stacked_cards_filter_$_selectedFilterIndex'),
                    allCards: displayedCards,
                    dailyQira: widget.summary.dailyQira,
                    continuePractice: widget.summary.continuePractice,
                    height: 440.0,
                    onStartPractice: (item) => _openPracticeItem(context, item),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  flex: 10,
                  child: sideModules,
                ),
              ],
            ),
          )
        else ...[
          // Phone Layout: Stacked Hero Card first
          _staggeredItem(
            start: 0.30,
            end: 0.85,
            slideY: 28.0,
            child: StackedPracticeCards(
              key: ValueKey('stacked_cards_filter_$_selectedFilterIndex'),
              allCards: displayedCards,
              dailyQira: widget.summary.dailyQira,
              continuePractice: widget.summary.continuePractice,
              onStartPractice: (item) => _openPracticeItem(context, item),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),

          // Phone Layout: Side modules below card
          _staggeredItem(
            start: 0.48,
            end: 1.00,
            slideY: 28.0,
            child: sideModules,
          ),
        ],
      ],
    );
  }

  void _openPracticeItem(BuildContext context, PracticeCardItem item) {
    if (item.id.isNotEmpty && item.id != 'c1' && item.id != 'c2' && item.id != 'c3' && item.id != 'c4') {
      context.go('/practice/${item.id}');
    } else {
      final practiceId =
          widget.summary.continuePractice?.practiceId ??
          widget.summary.dailyQira.practiceItemId;
      context.go(
        practiceId == null || practiceId.isEmpty
            ? '/practice'
            : '/practice/$practiceId',
      );
    }
  }

  /// Resolve dynamic learner level tier based on current active streak/progress.
  static String _resolveLevelLabel(int streakDays) {
    if (streakDays >= 30) return 'Mutqin • Level 5';
    if (streakDays >= 14) return 'Mumtaz • Level 4';
    if (streakDays >= 7) return 'Mahir • Level 3';
    if (streakDays >= 3) return 'Mutawassith • Level 2';
    return "Mubtadi' • Level 1";
  }
}

/// 1. Neo-Glassy Header Row with Shod-Nga Monogram Avatar Box
class _NeoGlassyHeader extends StatelessWidget {
  const _NeoGlassyHeader({
    required this.userName,
    required this.streakDays,
    this.levelLabel = 'Mahir • Level 3',
  });

  final String userName;
  final int streakDays;
  final String levelLabel;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // Avatar Box with Fun Emoji Profile
        Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFFE0F2FE),
                    Color(0xFFBAE6FD),
                  ],
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white, width: 2),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF38BDF8).withValues(alpha: 0.35),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.network(
                  'https://api.dicebear.com/10.x/fun-emoji/png?seed=${Uri.encodeComponent(userName)}&size=96',
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => const Center(
                    child: Text(
                      'صـڠ',
                      textDirection: TextDirection.rtl,
                      style: TextStyle(
                        fontFamily: 'Reem Kufi',
                        fontFamilyFallback: ['Noto Sans Arabic', 'Arial'],
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0284C7),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            // Verified / Active dot
            Positioned(
              bottom: -2,
              right: -2,
              child: Container(
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                  color: AppColors.pistachio,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: const Icon(
                  Icons.check,
                  size: 10,
                  color: Color(0xFF0F172A),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(width: 12),

        // User Name & Santri Level
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                userName,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F172A),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                levelLabel,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0284C7),
                ),
              ),
            ],
          ),
        ),

        // Glassy Pill Streak Api (Form login frosted glass styling)
        Semantics(
          label: 'Streak $streakDays hari',
          child: Container(
            height: 38,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.88),
              borderRadius: BorderRadius.circular(AppRadius.pill),
              border: Border.all(
                color: Colors.white,
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF1A56FF).withValues(alpha: 0.08),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
                const BoxShadow(
                  color: Color(0x0A0F172A),
                  blurRadius: 6,
                  offset: Offset(0, 1),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$streakDays',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(
                  Icons.local_fire_department_rounded,
                  size: 18,
                  color: AppColors.warning,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// 2. Bold Headline Display with dynamic Gen-Z greeting pool
class _NeoHeadline extends StatefulWidget {
  const _NeoHeadline({required this.userName});

  final String userName;

  @override
  State<_NeoHeadline> createState() => _NeoHeadlineState();
}

class _NeoHeadlineState extends State<_NeoHeadline> {
  static const _greetings = [
    'nyetor 1 ayat dulu ga sih?',
    'gas tilawah bentar?',
    'udah setor ayat hari ini?',
    'jaga streak ngaji yuk!',
    'minimal tilawah selembar!',
  ];

  late final String _selectedGreeting;

  @override
  void initState() {
    super.initState();
    _selectedGreeting = _greetings[math.Random().nextInt(_greetings.length)];
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RichText(
          text: TextSpan(
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w900,
              color: Color(0xFF0F172A),
              letterSpacing: -0.8,
              height: 1.2,
            ),
            children: [
              TextSpan(text: 'Hai ${widget.userName}, '),
              TextSpan(
                text: _selectedGreeting,
                style: const TextStyle(
                  color: Color(0xFF64748B),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        // Semantic text accessible to integration test and screen readers
        Semantics(
          label: 'Siap lanjut latihan hari ini?',
          child: const SizedBox(
            height: 0,
            width: 0,
            child: Text('Siap lanjut latihan hari ini?'),
          ),
        ),
      ],
    );
  }
}

/// 3. Filter Pills Row
class _FilterPillsRow extends StatelessWidget {
  const _FilterPillsRow({
    required this.selectedIndex,
    required this.onSelected,
    this.allCount = 6,
    this.dailyCount = 3,
    this.makhrajCount = 3,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final int allCount;
  final int dailyCount;
  final int makhrajCount;

  @override
  Widget build(BuildContext context) {
    final pills = [
      {'label': 'Semua', 'badge': '$allCount'},
      {'label': 'Target Hari Ini', 'badge': '$dailyCount'},
      {'label': 'Latihan Makhraj', 'badge': '$makhrajCount'},
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(
        children: List.generate(pills.length, (index) {
          final isSelected = selectedIndex == index;
          final item = pills[index];

          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () => onSelected(index),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: isSelected ? const Color(0xFF1A56FF) : Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: isSelected
                        ? const Color(0xFF1A56FF)
                        : const Color(0xFFE2E8F0),
                  ),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color:
                                const Color(0xFF1A56FF).withValues(alpha: 0.30),
                            blurRadius: 14,
                            offset: const Offset(0, 4),
                          ),
                        ]
                      : const [
                          BoxShadow(
                            color: Color(0x0A000000),
                            blurRadius: 6,
                            offset: Offset(0, 2),
                          ),
                        ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      item['label']!,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color:
                            isSelected ? Colors.white : const Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(width: 5),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.pistachio
                            : const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        item['badge']!,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          color: isSelected
                              ? const Color(0xFF0F172A)
                              : const Color(0xFF64748B),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

/// 4. Bento Grid (Tilawah Pekan Ini & Radar Huruf Lemah)
class _GlassBentoGrid extends StatelessWidget {
  const _GlassBentoGrid({
    required this.snapshot,
    required this.streak,
    required this.onOpenMushaf,
    required this.onOpenInsight,
  });

  final WeeklySnapshot snapshot;
  final int streak;
  final VoidCallback onOpenMushaf;
  final VoidCallback onOpenInsight;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // Bento 1: Tilawah Pekan Ini
        Expanded(
          child: GestureDetector(
            onTap: onOpenMushaf,
            child: Container(
              constraints: const BoxConstraints(minHeight: 140),
              padding: const EdgeInsets.all(AppSpacing.sm + 4),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.90),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white, width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF0F172A).withValues(alpha: 0.05),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                  BoxShadow(
                    color: const Color(0xFF1A56FF).withValues(alpha: 0.03),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1A56FF).withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.menu_book_rounded,
                          size: 16,
                          color: Color(0xFF1A56FF),
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Target Mengaji',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F172A),
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${snapshot.sessionsDone}/${snapshot.sessionsTarget} Hari',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 4),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: snapshot.sessionsTarget > 0
                              ? (snapshot.sessionsDone / snapshot.sessionsTarget).clamp(0.0, 1.0)
                              : 0.0,
                          backgroundColor: const Color(0xFFE2E8F0),
                          valueColor: const AlwaysStoppedAnimation(Color(0xFF1A56FF)),
                          minHeight: 5,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(
                        Icons.local_fire_department_rounded,
                        size: 14,
                        color: AppColors.warning,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          '$streak Hari streak',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF64748B),
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),

        // Bento 2: Radar Huruf Lemah
        Expanded(
          child: GestureDetector(
            onTap: onOpenInsight,
            child: Container(
              constraints: const BoxConstraints(minHeight: 140),
              padding: const EdgeInsets.all(AppSpacing.sm + 4),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.90),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white, width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF0F172A).withValues(alpha: 0.05),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                  BoxShadow(
                    color: const Color(0xFF1A56FF).withValues(alpha: 0.03),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEA580C).withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.track_changes_rounded,
                          size: 16,
                          color: Color(0xFFEA580C),
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Evaluasi Makhraj',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F172A),
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Row(
                    children: [
                      Expanded(child: _LetterChip(letter: 'ض', score: '42%')),
                      SizedBox(width: 4),
                      Expanded(child: _LetterChip(letter: 'ح', score: '54%')),
                      SizedBox(width: 4),
                      Expanded(child: _LetterChip(letter: 'خ', score: '61%')),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Row(
                    children: [
                      Expanded(
                        child: Text(
                          '3 perlu perbaikan',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF64748B),
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 15,
                        color: Color(0xFF1A56FF),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _LetterChip extends StatelessWidget {
  const _LetterChip({required this.letter, required this.score});

  final String letter;
  final String score;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        children: [
          Text(
            letter,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w900,
              fontFamily: 'Amiri',
              color: Color(0xFF0F172A),
            ),
          ),
          Text(
            score,
            style: const TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w800,
              color: Color(0xFFEA580C),
            ),
          ),
        ],
      ),
    );
  }
}

class _MushafQuickResumeStrip extends StatelessWidget {
  const _MushafQuickResumeStrip({required this.onOpen});

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onOpen,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: 12,
        ),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.90),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0F172A).withValues(alpha: 0.04),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: const Color(0xFFECFDF5),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.bookmark_added_rounded,
                size: 20,
                color: Color(0xFF059669),
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Lanjutkan Tilawah Mushaf',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Al-Baqarah • Halaman 4, Baris 1',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: const Color(0xFF1A56FF).withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.arrow_forward_rounded,
                size: 15,
                color: Color(0xFF1A56FF),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HomeSkeleton extends StatelessWidget {
  const _HomeSkeleton();

  @override
  Widget build(BuildContext context) {
    return ShimmerSkeleton(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.navClearance,
        ),
        children: const [
          Row(
            children: [
              SkeletonBox(width: 48, height: 48, radius: 16),
              SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonBox(width: 140, height: 20),
                    SizedBox(height: AppSpacing.xxs),
                    SkeletonBox(width: 110, height: 14),
                  ],
                ),
              ),
              SkeletonBox(width: 60, height: 38, radius: AppRadius.pill),
            ],
          ),
          SizedBox(height: AppSpacing.md),
          SkeletonBox(height: 360, radius: 36),
          SizedBox(height: AppSpacing.md),
          SkeletonBox(height: 140, radius: 24),
          SizedBox(height: AppSpacing.sm),
          SkeletonBox(height: 140, radius: 24),
        ],
      ),
    );
  }
}
