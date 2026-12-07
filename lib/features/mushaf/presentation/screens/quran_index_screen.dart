import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../../../../shared/widgets/neo_glassy_ambient_background.dart';
import '../../domain/entities/quran_page_model.dart';
import '../controllers/mushaf_page_controller.dart';
import '../widgets/bookmark_dialog_sheet.dart';

/// Gerbang Index Mushaf dengan 3 Tab: [ Surah ] [ Juz ] [ Halaman ]
/// Brand voice santai peer (Gen-Z) & clean Neo-Glassy.
class QuranIndexScreen extends ConsumerStatefulWidget {
  const QuranIndexScreen({super.key});

  @override
  ConsumerState<QuranIndexScreen> createState() => _QuranIndexScreenState();
}

class _QuranIndexScreenState extends ConsumerState<QuranIndexScreen>
    with TickerProviderStateMixin {
  late final TabController _tabController;
  late final AnimationController _staggerController;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _staggerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..forward();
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
    final mushafState = ref.watch(mushafPageControllerProvider);
    final lastPage = mushafState.pageNumber;
    final lastSurahName = mushafState.pageData.valueOrNull?.surahName ?? 'Al-Baqarah';

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          const NeoGlassyAmbientBackground(),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.md,
                0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. Header Ringkas (0.00 -> 0.40)
                  _staggeredItem(
                    start: 0.00,
                    end: 0.40,
                    slideY: -14.0,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 4, bottom: 12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Al-Qur\'an',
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
                                'Pilih surah, juz, atau langsung selembar',
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0x800F172A),
                                ),
                              ),
                            ],
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.bookmarks_rounded,
                              color: Color(0xFF1A56FF),
                              size: 24,
                            ),
                            tooltip: 'Daftar Bookmark',
                            onPressed: () {
                              BookmarkListSheet.show(
                                context,
                                onSelectPage: (p) => _openReader(context, p),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),

                  // 2. Card Terakhir Dibaca (0.15 -> 0.55)
                  _staggeredItem(
                    start: 0.15,
                    end: 0.55,
                    slideY: 18.0,
                    child: _buildResumeCard(context, lastSurahName, lastPage),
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

                  // 4. Tab Bar (Surah | Juz | Halaman) (0.38 -> 0.78)
                  _staggeredItem(
                    start: 0.38,
                    end: 0.78,
                    slideX: 14.0,
                    slideY: 0.0,
                    child: _buildSegmentedTabBar(),
                  ),
                  const SizedBox(height: 10),

                  // 5. Tab View Content (0.45 -> 1.00) - NeverScrollable to disable horizontal gesture
                  Expanded(
                    child: _staggeredItem(
                      start: 0.45,
                      end: 1.00,
                      slideY: 20.0,
                      child: TabBarView(
                        controller: _tabController,
                        physics: const NeverScrollableScrollPhysics(),
                        children: [
                          _buildSurahList(context),
                          _buildJuzList(context),
                          _buildPageGrid(context),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResumeCard(BuildContext context, String surahName, int page) {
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
                  child: const Text(
                    'TERAKHIR DIBACA',
                    style: TextStyle(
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
                  'Terakhir nyampe sini nih, gas lanjutin!',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Colors.white.withValues(alpha: 0.9),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$surahName • Halaman $page',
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
            onPressed: () => _openReader(context, page),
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
        onChanged: (val) => setState(() => _searchQuery = val.trim().toLowerCase()),
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: Color(0xFF0F172A),
        ),
        decoration: InputDecoration(
          hintText: 'Cari surah atau nomor halaman...',
          hintStyle: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: const Color(0xFF0F172A).withValues(alpha: 0.4),
          ),
          prefixIcon: const Icon(Icons.search_rounded, size: 20, color: Color(0xFF1A56FF)),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.close_rounded, size: 18),
                  onPressed: () {
                    _searchController.clear();
                    setState(() => _searchQuery = '');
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
            Tab(text: 'Surah'),
            Tab(text: 'Juz'),
            Tab(text: 'Halaman'),
          ],
        ),
      ),
    );
  }

  Widget _buildSurahList(BuildContext context) {
    if (_searchQuery.isEmpty) {
      // Default: Hanya tampilkan 3 Surah Terakhir & Pilihan
      const curatedSurahs = [1, 2, 36, 67, 112];
      return ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 90),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'SERING DIBACA',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF64748B),
                  letterSpacing: 0.5,
                ),
              ),
              Text(
                '${curatedSurahs.length} surah',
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
          for (final surahNo in curatedSurahs) ...[
            _buildSurahTile(context, surahNo),
            const SizedBox(height: 6),
          ],
          const SizedBox(height: 12),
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
                    'Ketik nama atau nomor surah di kolom pencarian untuk membuka 114 surah lengkap.',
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
      );
    }

    final filtered = <int>[];
    for (var i = 1; i <= 114; i++) {
      final name = QuranSurahTable.getSurahName(i).toLowerCase();
      final numStr = '$i';
      if (name.contains(_searchQuery) || numStr.contains(_searchQuery)) {
        filtered.add(i);
      }
    }

    if (filtered.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.search_off_rounded, size: 36, color: Color(0xFF94A3B8)),
            const SizedBox(height: 8),
            Text(
              'Surah "$_searchQuery" tidak ditemukan',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF64748B)),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 90),
      itemCount: filtered.length,
      separatorBuilder: (_, _) => const SizedBox(height: 6),
      itemBuilder: (ctx, idx) => _buildSurahTile(context, filtered[idx]),
    );
  }

  Widget _buildSurahTile(BuildContext context, int surahNo) {
    final name = QuranSurahTable.getSurahName(surahNo);
    final arName = QuranSurahTable.getArabicName(surahNo);
    final approxPage = _getSurahStartPage(surahNo);

    return InkWell(
      onTap: () => _openReader(context, approxPage, mode: MushafViewMode.ayahList),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFF1F5F9)),
        ),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0xFF1A56FF).withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$surahNo',
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF1A56FF),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Halaman $approxPage',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF0F172A).withValues(alpha: 0.45),
                    ),
                  ),
                ],
              ),
            ),
            Text(
              arName,
              style: const TextStyle(
                fontFamily: 'LPMQIsepMisbah',
                fontFamilyFallback: ['Noto Naskh Arabic', 'Amiri'],
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1A56FF),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildJuzList(BuildContext context) {
    if (_searchQuery.isEmpty) {
      // Default: Highlight Juz 'Amma (Juz 30) & Juz Populer
      const popularJuz = [30, 1, 29, 28];
      return ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 90),
        children: [
          // Featured Card: Juz 30 (Juz 'Amma)
          InkWell(
            onTap: () => _openReader(context, 582, mode: MushafViewMode.ayahList),
            borderRadius: BorderRadius.circular(18),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF1A56FF), Color(0xFF2563EB)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF1A56FF).withValues(alpha: 0.25),
                    blurRadius: 14,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    alignment: Alignment.center,
                    child: const Text(
                      '30',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              'JUZ \'AMMA',
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFFCDF22B),
                                letterSpacing: 0.5,
                              ),
                            ),
                            SizedBox(width: 6),
                            Text(
                              '• Favorit Hafalan',
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: Colors.white70,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 2),
                        Text(
                          'An-Naba\' s.d. An-Nas',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Halaman 582 • 37 Surah Pendek',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 20),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          const Text(
            'JUZ PILIHAN LAINNYA',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: Color(0xFF64748B),
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 8),

          for (final juzNo in popularJuz.where((j) => j != 30)) ...[
            _buildJuzTile(context, juzNo),
            const SizedBox(height: 6),
          ],
          const SizedBox(height: 12),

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
                    'Ketik nomor juz (misal: "15" atau "Juz 7") di kolom pencarian untuk membuka 30 juz lengkap.',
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
      );
    }

    final filtered = <int>[];
    for (var i = 1; i <= 30; i++) {
      final str = '$i';
      final label = 'juz $i';
      if (str.contains(_searchQuery) || label.contains(_searchQuery)) {
        filtered.add(i);
      }
    }

    if (filtered.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.search_off_rounded, size: 36, color: Color(0xFF94A3B8)),
            const SizedBox(height: 8),
            Text(
              'Juz "$_searchQuery" tidak ditemukan',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF64748B)),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 90),
      itemCount: filtered.length,
      separatorBuilder: (_, _) => const SizedBox(height: 6),
      itemBuilder: (ctx, idx) => _buildJuzTile(context, filtered[idx]),
    );
  }

  Widget _buildJuzTile(BuildContext context, int juzNo) {
    final startPage = (juzNo - 1) * 20 + 2;
    final pageResolved = juzNo == 1 ? 1 : (startPage > 604 ? 604 : startPage);

    return InkWell(
      onTap: () => _openReader(context, pageResolved, mode: MushafViewMode.ayahList),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFF1F5F9)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFF1A56FF).withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'Juz $juzNo',
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF1A56FF),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                'Mulai Halaman $pageResolved',
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0F172A),
                ),
              ),
            ),
            const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Color(0xFF94A3B8)),
          ],
        ),
      ),
    );
  }

  Widget _buildPageGrid(BuildContext context) {
    if (_searchQuery.isNotEmpty) {
      final pageTarget = int.tryParse(_searchQuery);
      if (pageTarget != null && pageTarget >= 1 && pageTarget <= 604) {
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Halaman $pageTarget',
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF1A56FF),
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: () => _openReader(context, pageTarget, mode: MushafViewMode.ayahList),
                icon: const Icon(Icons.menu_book_rounded, size: 18),
                label: const Text('Buka Halaman Ini'),
              ),
            ],
          ),
        );
      }
    }

    // Default: Rekomendasi lompat halaman penting (Awal Mushaf, Tiap Juz, Juz 'Amma)
    final quickPages = [
      {'label': 'Awal Surah Al-Fatihah', 'page': 1},
      {'label': 'Awal Surah Al-Baqarah', 'page': 2},
      {'label': 'Awal Surah Al-Kahf', 'page': 293},
      {'label': 'Awal Surah Ya-Sin', 'page': 440},
      {'label': 'Awal Surah Al-Mulk', 'page': 562},
      {'label': 'Awal Juz \'Amma (An-Naba\')', 'page': 582},
      {'label': 'Surah Al-Ikhlas s.d. An-Nas', 'page': 604},
    ];

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 90),
      children: [
        const Text(
          'LOMPAT CEPAT KE HALAMAN POPULER',
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: Color(0xFF64748B),
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 8),
        for (final item in quickPages) ...[
          InkWell(
            onTap: () => _openReader(context, item['page'] as int),
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFF1F5F9)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: const Color(0xFF1A56FF).withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${item['page']}',
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1A56FF),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      item['label'] as String,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                  ),
                  const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Color(0xFF94A3B8)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
        ],
        const SizedBox(height: 12),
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
              Icon(Icons.edit_note_rounded, size: 18, color: Color(0xFF1A56FF)),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Ketik nomor 1 s.d. 604 di kolom pencarian untuk membuka halaman mana saja langsung.',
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
    );
  }

  void _openReader(BuildContext context, int page, {MushafViewMode mode = MushafViewMode.ayahList}) {
    ref.read(mushafPageControllerProvider.notifier).loadPage(page);
    ref.read(mushafPageControllerProvider.notifier).setViewMode(mode);
    context.push('/mushaf/reader?page=$page');
  }

  int _getSurahStartPage(int surahNo) {
    if (surahNo == 1) return 1;
    if (surahNo == 2) return 2;
    if (surahNo == 3) return 50;
    if (surahNo == 4) return 77;
    if (surahNo == 5) return 106;
    if (surahNo == 6) return 128;
    if (surahNo == 7) return 151;
    if (surahNo == 8) return 177;
    if (surahNo == 9) return 187;
    if (surahNo == 10) return 208;
    // Approximated linear distribution
    return ((surahNo - 1) * 5.2).clamp(1, 604).toInt();
  }
}
