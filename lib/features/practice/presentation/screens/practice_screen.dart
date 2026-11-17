import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../../../../shared/widgets/aqua_screen_scaffold.dart';
import '../../../../shared/widgets/smooth_content_transition.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../home/domain/entities/home_summary.dart';
import '../../../home/presentation/controllers/home_controller.dart';
import '../../domain/entities/practice_item.dart';
import '../controllers/practice_controller.dart';
import '../widgets/practice_card.dart';

/// Gate Latihan Kembar (Identik dengan Gate Mushaf, twist fokus ke Talaqqi Ayat & Makhraj)
class PracticeScreen extends ConsumerStatefulWidget {
  const PracticeScreen({super.key});

  @override
  ConsumerState<PracticeScreen> createState() => _PracticeScreenState();
}

class _PracticeScreenState extends ConsumerState<PracticeScreen>
    with TickerProviderStateMixin {
  late final TabController _tabController;
  late final AnimationController _staggerController;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(_onTabChanged);
    _staggerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..forward();
  }

  void _onTabChanged() {
    if (_tabController.indexIsChanging) return;
    final notifier = ref.read(practiceControllerProvider.notifier);
    switch (_tabController.index) {
      case 1:
        notifier.setFilter(PracticeFilter.juz30);
        break;
      case 2:
        notifier.setFilter(PracticeFilter.focusDad);
        break;
      default:
        notifier.setFilter(PracticeFilter.all);
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _staggerController.dispose();
    _searchController.dispose();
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
    final practiceState = ref.watch(practiceControllerProvider);
    final homeSummary = ref.watch(homeControllerProvider).valueOrNull;

    return AquaScreenScaffold(
      child: SmoothContentTransition(
        child: practiceState.when(
          loading: () =>
              const LoadingState(message: 'Memuat materi latihan...'),
          error: (error, _) => ErrorStateView(
            error: error,
            onRetry: () =>
                ref.read(practiceControllerProvider.notifier).refresh(),
          ),
          data: (state) => Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.md,
              0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. Header Gate Latihan (0.00 -> 0.40)
                _staggeredItem(
                  start: 0.00,
                  end: 0.40,
                  slideY: -14.0,
                  child: const Padding(
                    padding: EdgeInsets.only(top: 4, bottom: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Latihan',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF0F172A),
                            letterSpacing: -0.6,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Pilih frasa atau surah untuk evaluasi makhraj presisi',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0x800F172A),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // 2. Resume Card Latihan Terakhir (0.15 -> 0.55)
                _staggeredItem(
                  start: 0.15,
                  end: 0.55,
                  slideY: 18.0,
                  child: _buildResumeCard(context, homeSummary),
                ),
                const SizedBox(height: 14),

                // 3. Search Bar Modern (0.28 -> 0.68)
                _staggeredItem(
                  start: 0.28,
                  end: 0.68,
                  slideX: -12.0,
                  slideY: 0.0,
                  child: _buildSearchBar(),
                ),
                const SizedBox(height: 12),

                // 4. Tab Bar (Semua | Tajwid | Makhraj) (0.38 -> 0.78)
                _staggeredItem(
                  start: 0.38,
                  end: 0.78,
                  slideX: 14.0,
                  slideY: 0.0,
                  child: _buildSegmentedTabBar(),
                ),
                const SizedBox(height: 10),

                // 5. List Konten Latihan (0.45 -> 1.00)
                Expanded(
                  child: _staggeredItem(
                    start: 0.45,
                    end: 1.00,
                    slideY: 20.0,
                    child: _buildPracticeList(context, state.visibleItems),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildResumeCard(BuildContext context, HomeSummary? summary) {
    final continueItem = summary?.continuePractice;
    final dailyQira = summary?.dailyQira;

    final targetId = continueItem?.practiceId ?? dailyQira?.practiceItemId ?? 'c1';
    final surahLabel = continueItem?.surahName ?? dailyQira?.surahName ?? 'Al-Baqarah';
    final ayahLabel = continueItem?.ayahLabel ?? dailyQira?.ayahLabel ?? 'Ayat 17–24';
    final score = continueItem?.lastMatch;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1A56FF), Color(0xFF38BDF8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1A56FF).withValues(alpha: 0.3),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    score != null ? 'SKOR TERAKHIR: $score%' : 'TARGET HARI INI',
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Lanjut latihan makhraj ayat ini yuk!',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Colors.white.withValues(alpha: 0.9),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$surahLabel • $ayahLabel',
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    letterSpacing: -0.3,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          IconButton.filled(
            style: IconButton.styleFrom(
              backgroundColor: const Color(0xFFCDF22B),
              foregroundColor: const Color(0xFF0F172A),
              padding: const EdgeInsets.all(14),
            ),
            icon: const Icon(Icons.arrow_forward_rounded, size: 22),
            onPressed: () => context.go('/practice/$targetId'),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: TextField(
        controller: _searchController,
        onChanged: ref.read(practiceControllerProvider.notifier).search,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: Color(0xFF0F172A),
        ),
        decoration: InputDecoration(
          hintText: 'Cari surah, ayat, atau huruf makhraj...',
          hintStyle: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: const Color(0xFF0F172A).withValues(alpha: 0.4),
          ),
          prefixIcon: const Icon(Icons.search_rounded, size: 20, color: Color(0xFF1A56FF)),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.close_rounded, size: 18),
                  onPressed: () {
                    _searchController.clear();
                    ref.read(practiceControllerProvider.notifier).search('');
                    setState(() {});
                  },
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        ),
      ),
    );
  }

  Widget _buildSegmentedTabBar() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(14),
      ),
      padding: const EdgeInsets.all(4),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: TabBar(
          controller: _tabController,
          indicatorSize: TabBarIndicatorSize.tab,
          dividerColor: Colors.transparent,
          splashBorderRadius: BorderRadius.circular(10),
          overlayColor: WidgetStateProperty.resolveWith<Color?>((states) {
            if (states.contains(WidgetState.pressed) || states.contains(WidgetState.hovered)) {
              return const Color(0xFF1A56FF).withValues(alpha: 0.06);
            }
            return Colors.transparent;
          }),
          indicator: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF1A56FF).withValues(alpha: 0.08),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          labelColor: const Color(0xFF1A56FF),
          unselectedLabelColor: const Color(0xFF64748B),
          labelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
          unselectedLabelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          tabs: const [
            Tab(text: 'Semua'),
            Tab(text: 'Juz 30'),
            Tab(text: 'Huruf ض'),
          ],
        ),
      ),
    );
  }

  Widget _buildPracticeList(BuildContext context, List<PracticeItem> items) {
    if (items.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.search_off_rounded, size: 36, color: Color(0xFF94A3B8)),
            const SizedBox(height: 8),
            const Text(
              'Materi latihan tidak ditemukan',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF64748B)),
            ),
          ],
        ),
      );
    }

    final isSearching = _searchController.text.trim().isNotEmpty;
    // Jika tidak sedang mencari, batasi tampilan hanya 3 materi kurasi
    final displayedItems = isSearching ? items : items.take(3).toList();

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 90),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              isSearching ? 'HASIL PENCARIAN' : 'MATERI REKOMENDASI HARI INI',
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: Color(0xFF64748B),
                letterSpacing: 0.5,
              ),
            ),
            Text(
              '${displayedItems.length} dari ${items.length} materi',
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: Color(0xFF94A3B8),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        for (final item in displayedItems) ...[
          PracticeCard(
            item: item,
            onTap: () => context.go('/practice/${item.id}'),
          ),
          const SizedBox(height: 8),
        ],
        if (!isSearching && items.length > 3) ...[
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF1A56FF).withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: const Color(0xFF1A56FF).withValues(alpha: 0.12),
              ),
            ),
            child: const Row(
              children: [
                Icon(Icons.search_rounded, size: 16, color: Color(0xFF1A56FF)),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Gunakan kolom pencarian atau tab filter untuk menjelajahi materi latihan lainnya.',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF334155),
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}