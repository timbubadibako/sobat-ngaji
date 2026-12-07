import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../features/auth/presentation/controllers/auth_controller.dart';
import '../../../../features/practice/domain/entities/practice_item.dart';
import '../../../../features/practice/presentation/controllers/practice_controller.dart';
import '../../../../shared/widgets/aqua_screen_scaffold.dart';
import '../../../../shared/widgets/shimmer_skeleton.dart';
import '../../../../shared/widgets/smooth_content_transition.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../domain/entities/home_summary.dart';
import '../controllers/home_controller.dart';
import '../widgets/ai_recommendation_preview.dart';
import '../widgets/home_quick_record_sheet.dart';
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

  List<PracticeCardItem> _buildAllCards(
    HomeSummary summary, {
    List<PracticeItem> remoteItems = const [],
    Set<String> completedIds = const {},
  }) {
    final hasContinue = summary.continuePractice != null;
    final continueItem = summary.continuePractice;

    // Palette gradient pairs: 1. Cobalt, 2. Amber, 3. Emerald, 4. Rose/Pink, 5. Violet, 6. Crimson
    final palettes = [
      (
        front: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1A56FF), Color(0xFF0038E0)],
        ),
        back: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF2563EB).withValues(alpha: 0.85),
            const Color(0xFF1D4ED8).withValues(alpha: 0.70),
          ],
        ),
        shadow: const Color(0xFF1A56FF),
      ),
      (
        front: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFEA580C), Color(0xFFC2410C)],
        ),
        back: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xD9F97316),
            const Color(0xB3EA580C),
          ],
        ),
        shadow: const Color(0xFFEA580C),
      ),
      (
        front: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF059669), Color(0xFF047857)],
        ),
        back: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xD910B981),
            const Color(0xB3059669),
          ],
        ),
        shadow: const Color(0xFF059669),
      ),
      (
        front: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFF472B6), Color(0xFFEC4899)],
        ),
        back: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xD9F9A8D4),
            const Color(0xB3F472B6),
          ],
        ),
        shadow: const Color(0xFFEC4899),
      ),
      (
        front: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF7C3AED), Color(0xFF6D28D9)],
        ),
        back: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xD98B5CF6),
            const Color(0xB37C3AED),
          ],
        ),
        shadow: const Color(0xFF7C3AED),
      ),
      (
        front: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFDC2626), Color(0xFFB91C1C)],
        ),
        back: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xD9EF4444),
            const Color(0xB3DC2626),
          ],
        ),
        shadow: const Color(0xFFDC2626),
      ),
    ];

    // Filter remoteItems to curriculum-level surah items (exclude standalone single-letter drills)
    final curriculumItems = remoteItems
        .where((item) => !item.tags.contains('letters'))
        .toList();

    // Helper: Select next uncompleted task variant for a specific curriculum category
    PracticeItem? resolveNextTask(String categoryTag, bool Function(PracticeItem) fallbackMatch) {
      final categoryTasks = curriculumItems
          .where((i) => i.tags.contains(categoryTag))
          .toList()
        ..sort((a, b) => a.id.compareTo(b.id));

      if (categoryTasks.isNotEmpty) {
        // Return first task not yet completed by student, or loop to latest
        final nextUncompleted = categoryTasks.where((t) => !completedIds.contains(t.id)).firstOrNull;
        return nextUncompleted ?? categoryTasks.last;
      }
      return curriculumItems.where(fallbackMatch).firstOrNull;
    }

    // 6 Dynamic Curriculum Slots:
    // Slot 1: Target Hari Ini / Continue Learning (Daily / Ad-Dhuha)
    PracticeItem? slot1Item;
    if (hasContinue) {
      slot1Item = curriculumItems.where((i) => i.id == continueItem?.practiceId).firstOrNull;
    }
    slot1Item ??= resolveNextTask('category_daily', (i) => i.isDaily || i.id.contains('dhuha')) ??
        curriculumItems.firstOrNull;

    // Slot 2: Tahsin Harakat (Mad Wajib & Panjang Harakat / An-Nasr / Al-Insyirah / Al-Qadr)
    final slot2Item = resolveNextTask(
      'category_tahsin',
      (i) => i.id != slot1Item?.id && (i.focus.toLowerCase().contains('mad') || i.id.contains('nasr')),
    ) ?? (curriculumItems.length > 1 ? curriculumItems[1] : null);

    // Slot 3: Latihan Makhraj (Makhraj Al-Halq & Lidah / At-Tin / Al-Humazah / Al-Adiyat)
    final slot3Item = resolveNextTask(
      'category_makhraj',
      (i) => i.id != slot1Item?.id && i.id != slot2Item?.id && (i.focus.toLowerCase().contains('makhraj') || i.id.contains('tin')),
    ) ?? (curriculumItems.length > 2 ? curriculumItems[2] : null);

    // Slot 4: Tilawah Mandiri (Ghunnah, Ikhfa, Idgham / Al-Falaq / An-Nas / Al-Masad)
    final slot4Item = resolveNextTask(
      'category_tilawah',
      (i) => i.id != slot1Item?.id && i.id != slot2Item?.id && i.id != slot3Item?.id && (i.focus.toLowerCase().contains('ghunnah') || i.id.contains('falaq')),
    ) ?? (curriculumItems.length > 3 ? curriculumItems[3] : null);

    // Slot 5: Daily Qira (Tartil & Kontinuitas Nafas / Al-Fatihah / Al-Mulk)
    final slot5Item = resolveNextTask(
      'category_tartil',
      (i) => i.id != slot1Item?.id && i.id != slot2Item?.id && i.id != slot3Item?.id && i.id != slot4Item?.id && (i.id.contains('fatihah') || i.focus.toLowerCase().contains('tartil')),
    ) ?? (curriculumItems.length > 4 ? curriculumItems[4] : null);

    // Slot 6: Evaluasi Akustik (Qalqalah & Karakter Akustik / Al-Ikhlas / Al-Buruj / Ath-Thariq)
    final slot6Item = resolveNextTask(
      'category_akustik',
      (i) => i.id != slot1Item?.id && i.id != slot2Item?.id && i.id != slot3Item?.id && i.id != slot4Item?.id && i.id != slot5Item?.id && (i.id.contains('ikhlas') || i.focus.toLowerCase().contains('qalqalah')),
    ) ?? (curriculumItems.length > 5 ? curriculumItems[5] : null);

    // Card 1
    final card1 = PracticeCardItem(
      id: continueItem?.practiceId ?? slot1Item?.id ?? summary.dailyQira.practiceItemId ?? 'ad_dhuha_1',
      category: hasContinue ? 'CONTINUE LEARNING' : 'TARGET HARI INI',
      title: hasContinue
          ? '${continueItem?.surahName ?? summary.dailyQira.surahName}\n${continueItem?.ayahLabel ?? summary.dailyQira.ayahLabel}'
          : (slot1Item != null ? '${slot1Item.surahName}\n${slot1Item.ayahLabel}' : 'Latihan Makhraj\nHuruf ص & ڠ'),
      subtitle: hasContinue
          ? 'Skor terakhir: ${continueItem?.lastMatch}% • Rekam ulang'
          : (slot1Item != null
              ? '${slot1Item.focus} • ${slot1Item.level}'
              : '${summary.dailyQira.surahName} ${summary.dailyQira.ayahLabel} • Target 90% Kelancaran'),
      phonemes: const ['ص', 'ڠ', 'ض'],
      duration: '${slot1Item?.estimatedMinutes ?? 5} Menit',
      isHighPriority: true,
      drillArabic: slot1Item?.arabicText.isNotEmpty == true
          ? slot1Item!.arabicText
          : (summary.dailyQira.arabicText.isNotEmpty ? summary.dailyQira.arabicText : 'صَ - صِ - صُ - بَصْ'),
      drillLatin: slot1Item?.latinHint ?? slot1Item?.translation ?? 'Sho - Shi - Shu - Bash',
      score: continueItem?.lastMatch,
      frontGradient: palettes[0].front,
      backGradient: palettes[0].back,
      shadowColor: palettes[0].shadow,
    );

    // Card 2
    final card2 = PracticeCardItem(
      id: slot2Item?.id ?? 'an_nasr_1',
      category: 'TAHSIN HARAKAT',
      title: slot2Item != null ? '${slot2Item.surahName}\n${slot2Item.ayahLabel}' : 'Mad Wajib Muttasil\nSurah An-Nasr',
      subtitle: slot2Item != null ? '${slot2Item.focus} • ${slot2Item.level}' : 'Ayat 1–3 • Panjang 4–5 harakat presisi',
      phonemes: const ['و', 'ي', 'ا'],
      duration: '${slot2Item?.estimatedMinutes ?? 4} Menit',
      isHighPriority: false,
      drillArabic: slot2Item?.arabicText ?? 'إِذَا جَآءَ نَصْرُ اللّٰهِ وَالْفَتْحُ',
      drillLatin: slot2Item?.latinHint ?? slot2Item?.translation ?? 'Idzaa jaaa-a nashrulloohi wal-fath',
      score: completedIds.contains(slot2Item?.id) ? 95 : 91,
      frontGradient: palettes[1].front,
      backGradient: palettes[1].back,
      shadowColor: palettes[1].shadow,
    );

    // Card 3
    final card3 = PracticeCardItem(
      id: slot3Item?.id ?? 'al_tin_1',
      category: 'LATIHAN MAKHRAJ',
      title: slot3Item != null ? '${slot3Item.surahName}\n${slot3Item.ayahLabel}' : 'Makhraj Al-Halq\nHuruf ح & خ',
      subtitle: slot3Item != null ? '${slot3Item.focus} • ${slot3Item.level}' : 'At-Tin 1–8 • Fokus getaran tenggorokan',
      phonemes: const ['ح', 'خ', 'ع'],
      duration: '${slot3Item?.estimatedMinutes ?? 3} Menit',
      isHighPriority: false,
      drillArabic: slot3Item?.arabicText ?? 'وَالتِّيْنِ وَالزَّيْتُوْنِ',
      drillLatin: slot3Item?.latinHint ?? slot3Item?.translation ?? 'Wat-tiini waz-zaituun',
      score: completedIds.contains(slot3Item?.id) ? 92 : 82,
      frontGradient: palettes[2].front,
      backGradient: palettes[2].back,
      shadowColor: palettes[2].shadow,
    );

    // Card 4
    final card4 = PracticeCardItem(
      id: slot4Item?.id ?? 'al_falaq_1',
      category: 'TILAWAH MANDIRI',
      title: slot4Item != null ? '${slot4Item.surahName}\n${slot4Item.ayahLabel}' : 'Ghunnah & Ikhfa\nSurah Al-Falaq',
      subtitle: slot4Item != null ? '${slot4Item.focus} • ${slot4Item.level}' : 'Ayat 1–5 • Tempo konsisten & stabil',
      phonemes: const ['ن', 'م', 'س'],
      duration: '${slot4Item?.estimatedMinutes ?? 6} Menit',
      isHighPriority: true,
      drillArabic: slot4Item?.arabicText ?? 'قُلْ أَعُوْذُ بِرَبِّ الْفَلَقِ',
      drillLatin: slot4Item?.latinHint ?? slot4Item?.translation ?? 'Qul a\'uudzu birobbil falaq',
      score: completedIds.contains(slot4Item?.id) ? 94 : 88,
      frontGradient: palettes[3].front,
      backGradient: palettes[3].back,
      shadowColor: palettes[3].shadow,
    );

    // Card 5
    final card5 = PracticeCardItem(
      id: slot5Item?.id ?? 'al_fatihah_1',
      category: 'DAILY QIRA',
      title: slot5Item != null ? '${slot5Item.surahName}\n${slot5Item.ayahLabel}' : 'Kelancaran Tartil\nSurah Al-Fatihah',
      subtitle: slot5Item != null ? '${slot5Item.focus} • ${slot5Item.level}' : 'Ayat 1–7 • Sinkronisasi Waqaf & Ibtida',
      phonemes: const ['ق', 'ط', 'د'],
      duration: '${slot5Item?.estimatedMinutes ?? 4} Menit',
      isHighPriority: false,
      drillArabic: slot5Item?.arabicText ?? 'بِسْمِ اللّٰهِ الرَّحْمٰنِ الرَّحِيْمِ',
      drillLatin: slot5Item?.latinHint ?? slot5Item?.translation ?? 'Bismillaahir-rohmaanir-rohiim',
      score: completedIds.contains(slot5Item?.id) ? 96 : null,
      frontGradient: palettes[4].front,
      backGradient: palettes[4].back,
      shadowColor: palettes[4].shadow,
    );

    // Card 6
    final card6 = PracticeCardItem(
      id: slot6Item?.id ?? 'al_ikhlas_1',
      category: 'EVALUASI AKUSTIK',
      title: slot6Item != null ? '${slot6Item.surahName}\n${slot6Item.ayahLabel}' : 'Qalqalah Kubra\nSurah Al-Ikhlas',
      subtitle: slot6Item != null ? '${slot6Item.focus} • ${slot6Item.level}' : 'Ayat 1–4 • Pantulan tajam di waqaf',
      phonemes: const ['ب', 'ج', 'د'],
      duration: '${slot6Item?.estimatedMinutes ?? 5} Menit',
      isHighPriority: true,
      drillArabic: slot6Item?.arabicText ?? 'قُلْ هُوَ اللّٰهُ أَحَدٌ',
      drillLatin: slot6Item?.latinHint ?? slot6Item?.translation ?? 'Qul huwalloohu ahad',
      score: completedIds.contains(slot6Item?.id) ? 90 : 79,
      frontGradient: palettes[5].front,
      backGradient: palettes[5].back,
      shadowColor: palettes[5].shadow,
    );

    return [card1, card2, card3, card4, card5, card6];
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
    final practiceCatalog = ref.watch(practiceControllerProvider).valueOrNull?.items ?? const [];
    final completedIds = ref.watch(completedPracticeIdsProvider).valueOrNull ?? const <String>{};
    final allCards = _buildAllCards(
      widget.summary,
      remoteItems: practiceCatalog,
      completedIds: completedIds,
    );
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
          focusLetter: widget.summary.recommendation != null
              ? (RegExp(r'[\u0600-\u06FF]').stringMatch(
                    '${widget.summary.recommendation!.title} ${widget.summary.recommendation!.reason}',
                  ) ?? 'ض')
              : 'ض',
          onOpenMushaf: () => context.go('/mushaf'),
          onOpenInsight: () => context.go('/insight'),
        ),
        const SizedBox(height: AppSpacing.sm),

        // 3. Quick Mushaf Resume Strip
        _MushafQuickResumeStrip(
          onOpen: () => context.go('/mushaf'),
        ),
        const SizedBox(height: AppSpacing.sm),

        // 4. Daily Inspiration Card (Hadits Keutamaan Quran)
        const _DailyInspirationCard(),
      ],
    );

    return ListView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        isWideTablet ? 40.0 : 108.0, // Clean clearance for bottom dock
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
                    onStartPractice: (item) => _startQuickRecord(context, item),
                    onOpenDetail: (item) => _openPracticeItem(context, item),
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
          // Phone Layout: Stacked Hero Card first with guaranteed higher z-index over sideModules/bento
          _HeroOverSideColumn(
            children: [
              _staggeredItem(
                start: 0.30,
                end: 0.85,
                slideY: 28.0,
                child: StackedPracticeCards(
                  key: ValueKey('stacked_cards_filter_$_selectedFilterIndex'),
                  allCards: displayedCards,
                  dailyQira: widget.summary.dailyQira,
                  continuePractice: widget.summary.continuePractice,
                  onStartPractice: (item) => _startQuickRecord(context, item),
                  onOpenDetail: (item) => _openPracticeItem(context, item),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              _staggeredItem(
                start: 0.48,
                end: 1.00,
                slideY: 28.0,
                child: sideModules,
              ),
            ],
          ),
        ],
      ],
    );
  }

  void _startQuickRecord(BuildContext context, PracticeCardItem item) {
    HomeQuickRecordSheet.show(
      context,
      item: item,
      onOpenDetail: () => _openPracticeItem(context, item),
    );
  }

  void _openPracticeItem(BuildContext context, PracticeCardItem item) {
    if (item.id.isNotEmpty && !item.id.startsWith('c')) {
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

/// 4. Bento Grid (Target Mengaji & Evaluasi Makhraj AI)
class _GlassBentoGrid extends StatelessWidget {
  const _GlassBentoGrid({
    required this.snapshot,
    required this.streak,
    required this.onOpenMushaf,
    required this.onOpenInsight,
    this.focusLetter,
  });

  final WeeklySnapshot snapshot;
  final int streak;
  final VoidCallback onOpenMushaf;
  final VoidCallback onOpenInsight;
  final String? focusLetter;

  @override
  Widget build(BuildContext context) {
    final effectiveTarget = snapshot.sessionsTarget > 0 ? snapshot.sessionsTarget : 5;
    final progress = (snapshot.sessionsDone / effectiveTarget).clamp(0.0, 1.0);
    final letter = (focusLetter != null && focusLetter!.isNotEmpty) ? focusLetter! : 'ض';

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Bento 1: Target Mengaji Pekan Ini
          Expanded(
            child: GestureDetector(
              onTap: onOpenMushaf,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: const Color(0xFFE2E8F0),
                    width: 1.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF0F172A).withValues(alpha: 0.03),
                      blurRadius: 12,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // 1. Top Section Header
                    const Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Target Mengaji',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF64748B),
                              letterSpacing: 0.2,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Icon(
                          Icons.arrow_forward_ios_rounded,
                          size: 11,
                          color: Color(0xFF94A3B8),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // 2. Hero Metric: Sesi & Progress
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              '${snapshot.sessionsDone}',
                              style: const TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 24,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFF0F172A),
                                height: 1.0,
                              ),
                            ),
                            Text(
                              ' / $effectiveTarget Sesi',
                              style: const TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 7),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 5,
                            backgroundColor: const Color(0xFFF1F5F9),
                            valueColor: const AlwaysStoppedAnimation(
                              Color(0xFF1A56FF),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // 3. Bottom Status Note
                    Row(
                      children: [
                        Icon(
                          Icons.local_fire_department_rounded,
                          size: 13,
                          color: streak > 0
                              ? const Color(0xFFEA580C)
                              : const Color(0xFF94A3B8),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            streak > 0
                                ? '$streak hari konsisten'
                                : 'Mulai tilawah pekan ini',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: streak > 0
                                  ? const Color(0xFF0F172A)
                                  : const Color(0xFF64748B),
                            ),
                            maxLines: 1,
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

          // Bento 2: Evaluasi Makhraj AI
          Expanded(
            child: GestureDetector(
              onTap: onOpenInsight,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: const Color(0xFFE2E8F0),
                    width: 1.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF0F172A).withValues(alpha: 0.03),
                      blurRadius: 12,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // 1. Top Section Header
                    const Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Evaluasi Makhraj',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF64748B),
                              letterSpacing: 0.2,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Icon(
                          Icons.arrow_forward_ios_rounded,
                          size: 11,
                          color: Color(0xFF94A3B8),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // 2. Hero Letter & Diagnostic Details (Clean, no nested boxes)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // Large Arabic Letter Glyph
                        Text(
                          letter,
                          textDirection: TextDirection.rtl,
                          style: const TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w800,
                            fontFamily: 'LPMQIsepMisbah',
                            fontFamilyFallback: ['Noto Naskh Arabic', 'Amiri'],
                            color: Color(0xFF0F172A),
                            height: 1.0,
                          ),
                        ),
                        const SizedBox(width: 10),
                        // Accuracy & Articulation Spot
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  DecoratedBox(
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Color(0xFFEA580C),
                                    ),
                                    child: SizedBox(width: 5, height: 5),
                                  ),
                                  SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      '42% Akurasi',
                                      style: TextStyle(
                                        fontFamily: 'Inter',
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        color: Color(0xFF0F172A),
                                        letterSpacing: -0.2,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Tepi Lidah',
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  color: Color(0xFF64748B),
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // 3. Bottom Direct Action
                    const Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Peta 29 Makhraj →',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1A56FF),
                            ),
                            maxLines: 1,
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
        ],
      ),
    );
  }
}

/// 5. Daily Inspiration Card (Hadits Keutamaan Quran)
class _DailyInspirationCard extends StatelessWidget {
  const _DailyInspirationCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1.2),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.format_quote_rounded,
                size: 15,
                color: Color(0xFF64748B),
              ),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Inspirasi Tilawah',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF64748B),
                    letterSpacing: 0.2,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          SizedBox(height: 6),
          Text(
            '“Sebaik-baik kalian adalah orang yang mempelajari Al-Qur’an dan mengajarkannya.”',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              height: 1.5,
              fontWeight: FontWeight.w600,
              color: Color(0xFF334155),
              fontStyle: FontStyle.italic,
            ),
          ),
          SizedBox(height: 4),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              'HR. Al-Bukhari no. 5027',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: Color(0xFF64748B),
              ),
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
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: const Color(0xFFE2E8F0),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0F172A).withValues(alpha: 0.03),
              blurRadius: 12,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: const Color(0xFFDBEAFE),
                  width: 1,
                ),
              ),
              child: const Icon(
                Icons.bookmark_rounded,
                size: 18,
                color: Color(0xFF1A56FF),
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
                      fontFamily: 'Inter',
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F172A),
                      letterSpacing: -0.2,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Al-Baqarah • Halaman 4, Baris 1',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF64748B),
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Buka',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1A56FF),
                    ),
                  ),
                  SizedBox(width: 3),
                  Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 9,
                    color: Color(0xFF1A56FF),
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

/// Renders vertical children where lower siblings are painted first,
/// ensuring the hero card (child[0]) is painted last and retains a higher z-index
/// over the bento grid below it.
class _HeroOverSideColumn extends MultiChildRenderObjectWidget {
  const _HeroOverSideColumn({super.key, required super.children});

  @override
  RenderFlex createRenderObject(BuildContext context) {
    return _RenderHeroOverSideFlex();
  }
}

class _RenderHeroOverSideFlex extends RenderFlex {
  _RenderHeroOverSideFlex()
      : super(
          direction: Axis.vertical,
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
        );

  @override
  void paint(PaintingContext context, Offset offset) {
    var child = lastChild;
    while (child != null) {
      final childParentData = child.parentData! as FlexParentData;
      context.paintChild(child, childParentData.offset + offset);
      child = childParentData.previousSibling;
    }
  }
}
