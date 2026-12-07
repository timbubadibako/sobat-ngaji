import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../../domain/entities/weekly_insight.dart';

/// Rumpun Makhraj classification.
enum MakhrajCategory {
  all('Semua', '29'),
  halq('Tenggorokan', '6'),
  lisan('Lidah', '18'),
  syafatain('Bibir', '4');

  const MakhrajCategory(this.label, this.count);
  final String label;
  final String count;
}

class HijaiyahLetterInfo {
  const HijaiyahLetterInfo({
    required this.letter,
    required this.name,
    required this.category,
    required this.makhrajDetail,
    required this.defaultScore,
    this.tip,
  });

  final String letter;
  final String name;
  final MakhrajCategory category;
  final String makhrajDetail;
  final int defaultScore;
  final String? tip;
}

const List<HijaiyahLetterInfo> kAll29Hijaiyah = [
  HijaiyahLetterInfo(
    letter: 'ا',
    name: 'Alif',
    category: MakhrajCategory.all,
    makhrajDetail: 'Rongga tenggorokan & mulut (Al-Jauf)',
    defaultScore: 95,
  ),
  HijaiyahLetterInfo(
    letter: 'ب',
    name: 'Ba',
    category: MakhrajCategory.syafatain,
    makhrajDetail: 'Pertemuan kedua bibir rapat (Asy-Syafatain)',
    defaultScore: 91,
  ),
  HijaiyahLetterInfo(
    letter: 'ت',
    name: 'Ta',
    category: MakhrajCategory.lisan,
    makhrajDetail: 'Ujung lidah menempel pangkal gigi seri atas',
    defaultScore: 88,
  ),
  HijaiyahLetterInfo(
    letter: 'ث',
    name: 'Tsa',
    category: MakhrajCategory.lisan,
    makhrajDetail: 'Ujung lidah keluar sedikit di antara gigi seri',
    defaultScore: 62,
    tip: 'Keluarkan sedikit ujung lidah, jangan mendesis seperti Sin.',
  ),
  HijaiyahLetterInfo(
    letter: 'ج',
    name: 'Jim',
    category: MakhrajCategory.lisan,
    makhrajDetail: 'Tengah lidah menempel langit-langit atas keras',
    defaultScore: 86,
  ),
  HijaiyahLetterInfo(
    letter: 'ح',
    name: 'Ha',
    category: MakhrajCategory.halq,
    makhrajDetail: 'Tengah tenggorokan (Wasathul Halq)',
    defaultScore: 54,
    tip: 'Suara mengalir bersih dari tengah tenggorokan tanpa suara dada berat.',
  ),
  HijaiyahLetterInfo(
    letter: 'خ',
    name: 'Kha',
    category: MakhrajCategory.halq,
    makhrajDetail: 'Ujung tenggorokan mendekati anak lidah',
    defaultScore: 78,
  ),
  HijaiyahLetterInfo(
    letter: 'د',
    name: 'Dal',
    category: MakhrajCategory.lisan,
    makhrajDetail: 'Ujung lidah menempel pangkal gigi seri atas',
    defaultScore: 89,
  ),
  HijaiyahLetterInfo(
    letter: 'ذ',
    name: 'Dzal',
    category: MakhrajCategory.lisan,
    makhrajDetail: 'Ujung lidah bertemu tepi gigi seri atas',
    defaultScore: 84,
  ),
  HijaiyahLetterInfo(
    letter: 'ر',
    name: 'Ra',
    category: MakhrajCategory.lisan,
    makhrajDetail: 'Ujung lidah dekat gusi atas dengan getaran ringan',
    defaultScore: 92,
  ),
  HijaiyahLetterInfo(
    letter: 'ز',
    name: 'Zai',
    category: MakhrajCategory.lisan,
    makhrajDetail: 'Ujung lidah sejajar rongga antara gigi seri atas & bawah',
    defaultScore: 87,
  ),
  HijaiyahLetterInfo(
    letter: 'س',
    name: 'Sin',
    category: MakhrajCategory.lisan,
    makhrajDetail: 'Ujung lidah mendekati gigi seri bawah dengan desis tajam',
    defaultScore: 93,
  ),
  HijaiyahLetterInfo(
    letter: 'ش',
    name: 'Syin',
    category: MakhrajCategory.lisan,
    makhrajDetail: 'Tengah lidah dengan hembusan angin menyebar (Tafasysyi)',
    defaultScore: 85,
  ),
  HijaiyahLetterInfo(
    letter: 'ص',
    name: 'Shad',
    category: MakhrajCategory.lisan,
    makhrajDetail: 'Ujung lidah dekat gigi seri bawah terangkat tebal',
    defaultScore: 81,
  ),
  HijaiyahLetterInfo(
    letter: 'ض',
    name: 'Dhad',
    category: MakhrajCategory.lisan,
    makhrajDetail: 'Sisi/tepi lidah menempel dinding gigi geraham atas',
    defaultScore: 42,
    tip: 'Tepi lidah menempel rapat di geraham atas, hindari mirip Dal.',
  ),
  HijaiyahLetterInfo(
    letter: 'ط',
    name: 'Tha',
    category: MakhrajCategory.lisan,
    makhrajDetail: 'Ujung lidah menempel pangkal gigi seri atas dengan tebal',
    defaultScore: 86,
  ),
  HijaiyahLetterInfo(
    letter: 'ظ',
    name: 'Zha',
    category: MakhrajCategory.lisan,
    makhrajDetail: 'Ujung lidah bertemu tepi gigi seri atas dengan suara tebal',
    defaultScore: 80,
  ),
  HijaiyahLetterInfo(
    letter: 'ع',
    name: 'Ain',
    category: MakhrajCategory.halq,
    makhrajDetail: 'Tengah tenggorokan ditekan lembut (Wasathul Halq)',
    defaultScore: 85,
  ),
  HijaiyahLetterInfo(
    letter: 'غ',
    name: 'Ghain',
    category: MakhrajCategory.halq,
    makhrajDetail: 'Ujung tenggorokan atas (Adnal Halq)',
    defaultScore: 88,
  ),
  HijaiyahLetterInfo(
    letter: 'ف',
    name: 'Fa',
    category: MakhrajCategory.syafatain,
    makhrajDetail: 'Bibir bawah bagian dalam bertemu ujung gigi seri atas',
    defaultScore: 94,
  ),
  HijaiyahLetterInfo(
    letter: 'ق',
    name: 'Qaf',
    category: MakhrajCategory.lisan,
    makhrajDetail: 'Pangkal lidah paling belakang menempel langit-langit lunak',
    defaultScore: 89,
  ),
  HijaiyahLetterInfo(
    letter: 'ك',
    name: 'Kaf',
    category: MakhrajCategory.lisan,
    makhrajDetail: 'Pangkal lidah di bawah makhraj Qaf disertai desis (Hamas)',
    defaultScore: 92,
  ),
  HijaiyahLetterInfo(
    letter: 'ل',
    name: 'Lam',
    category: MakhrajCategory.lisan,
    makhrajDetail: 'Ujung kedua tepi lidah hingga ujung depan ke langit-langit',
    defaultScore: 96,
  ),
  HijaiyahLetterInfo(
    letter: 'م',
    name: 'Mim',
    category: MakhrajCategory.syafatain,
    makhrajDetail: 'Kedua bibir tertutup rapat disertai dengung (Ghunnah)',
    defaultScore: 97,
  ),
  HijaiyahLetterInfo(
    letter: 'ن',
    name: 'Nun',
    category: MakhrajCategory.lisan,
    makhrajDetail: 'Ujung lidah menempel gusi atas disertai dengung hidung',
    defaultScore: 98,
  ),
  HijaiyahLetterInfo(
    letter: 'و',
    name: 'Wau',
    category: MakhrajCategory.syafatain,
    makhrajDetail: 'Kedua bibir dimonyongkan membentuk bulatan',
    defaultScore: 90,
  ),
  HijaiyahLetterInfo(
    letter: 'هـ',
    name: 'Ha Besar',
    category: MakhrajCategory.halq,
    makhrajDetail: 'Pangkal tenggorokan paling dalam (Aqshal Halq)',
    defaultScore: 88,
  ),
  HijaiyahLetterInfo(
    letter: 'ء',
    name: 'Hamzah',
    category: MakhrajCategory.halq,
    makhrajDetail: 'Pangkal tenggorokan dengan suara tertahan mantap',
    defaultScore: 91,
  ),
  HijaiyahLetterInfo(
    letter: 'ي',
    name: 'Ya',
    category: MakhrajCategory.lisan,
    makhrajDetail: 'Tengah lidah terangkat ke langit-langit tanpa menutup',
    defaultScore: 95,
  ),
];

/// Peta Artikulasi 29 Huruf Hijaiyah dengan threshold warna Neo & filter rumpun.
class LetterArticulationMapCard extends StatefulWidget {
  const LetterArticulationMapCard({
    required this.masteryList,
    this.focusLetter = 'ض',
    super.key,
  });

  final List<LetterMastery> masteryList;
  final String focusLetter;

  @override
  State<LetterArticulationMapCard> createState() =>
      _LetterArticulationMapCardState();
}

class _LetterArticulationMapCardState extends State<LetterArticulationMapCard> {
  MakhrajCategory _selectedCategory = MakhrajCategory.all;
  HijaiyahLetterInfo? _inspectedLetter;

  @override
  void initState() {
    super.initState();
    // Default inspeksi ke huruf Dhad atau huruf fokus
    _inspectedLetter = kAll29Hijaiyah.firstWhere(
      (l) => l.letter.trim() == widget.focusLetter.trim(),
      orElse: () => kAll29Hijaiyah.firstWhere(
        (l) => l.letter == 'ض',
        orElse: () => kAll29Hijaiyah.first,
      ),
    );
  }

  int _getScoreForLetter(HijaiyahLetterInfo item) {
    final match = widget.masteryList.where(
      (m) => m.letter.trim() == item.letter.trim(),
    );
    if (match.isNotEmpty) {
      return match.first.score;
    }
    return item.defaultScore;
  }

  @override
  Widget build(BuildContext context) {
    final displayedLetters = kAll29Hijaiyah.where((info) {
      if (_selectedCategory == MakhrajCategory.all) return true;
      return info.category == _selectedCategory;
    }).toList();

    // Hitung distribusi 3 threshold skor
    int countMahir = 0; // >= 85
    int countSedang = 0; // 70 - 84
    int countEvaluasi = 0; // < 70

    for (final info in displayedLetters) {
      final s = _getScoreForLetter(info);
      if (s >= 85) {
        countMahir++;
      } else if (s >= 70) {
        countSedang++;
      } else {
        countEvaluasi++;
      }
    }

    final inspected = _inspectedLetter ?? displayedLetters.first;
    final inspectedScore = _getScoreForLetter(inspected);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.05),
            blurRadius: 18,
            offset: const Offset(0, 5),
          ),
          BoxShadow(
            color: const Color(0xFF1A56FF).withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          Row(
            children: [
              const Icon(
                Icons.grid_view_rounded,
                color: Color(0xFF1A56FF),
                size: 19,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Peta 29 Makhraj Huruf',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                    letterSpacing: -0.2,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF1F2),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFFDA4AF)),
                ),
                child: const Text(
                  '1 Perlu Evaluasi',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFFE11D48),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Clean Segmented Pill Tabs
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Row(
              children: [
                for (final cat in MakhrajCategory.values)
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        setState(() {
                          _selectedCategory = cat;
                        });
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        padding: const EdgeInsets.symmetric(vertical: 7),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: _selectedCategory == cat
                              ? Colors.white
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                          boxShadow: _selectedCategory == cat
                              ? [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.06),
                                    blurRadius: 4,
                                    offset: const Offset(0, 1),
                                  ),
                                ]
                              : null,
                        ),
                        child: Text(
                          cat == MakhrajCategory.all
                              ? 'Semua (29)'
                              : (cat == MakhrajCategory.lisan
                                  ? 'Lidah (18)'
                                  : (cat == MakhrajCategory.halq
                                      ? 'Tenggorokan (6)'
                                      : 'Bibir (4)')),
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: _selectedCategory == cat
                                ? const Color(0xFF0F172A)
                                : const Color(0xFF64748B),
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Dynamic Status Strip
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _selectedCategory == MakhrajCategory.all
                    ? 'Menampilkan seluruh 29 makhraj'
                    : (_selectedCategory == MakhrajCategory.lisan
                        ? 'Organ Lidah (Al-Lisan) • 18 Huruf'
                        : (_selectedCategory == MakhrajCategory.halq
                            ? 'Tenggorokan (Al-Halq) • 6 Huruf'
                            : 'Dua Bibir (Asy-Syafatain) • 4 Huruf')),
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF64748B),
                ),
              ),
              Text(
                '$countMahir Fasih • $countSedang Cukup • $countEvaluasi Kurang',
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF059669),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Uniform 6-Column Grid
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: displayedLetters.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 6,
              crossAxisSpacing: 6,
              mainAxisSpacing: 6,
              childAspectRatio: 0.95,
            ),
            itemBuilder: (context, index) {
              final item = displayedLetters[index];
              final score = _getScoreForLetter(item);
              final isInspected = inspected.letter == item.letter;
              final isFocus = item.letter.trim() == widget.focusLetter.trim();

              return _LetterTile(
                item: item,
                score: score,
                isFocus: isFocus,
                isInspected: isInspected,
                onTap: () {
                  setState(() {
                    _inspectedLetter = item;
                  });
                },
              );
            },
          ),
          const SizedBox(height: 14),

          // Integrated Letter Inspector Card
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Huruf ${inspected.name} (${inspected.letter}) • $inspectedScore% ${inspectedScore >= 85 ? '(Fasih)' : (inspectedScore >= 70 ? '(Cukup)' : '(Perlu Drill)')}',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: inspectedScore < 70
                              ? const Color(0xFFE11D48)
                              : const Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        inspected.makhrajDetail,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF64748B),
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                TextButton(
                  style: TextButton.styleFrom(
                    backgroundColor: const Color(0xFF1A56FF),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
                  onPressed: () => _showLetterDetail(context, inspected, inspectedScore),
                  child: const Text(
                    'Detail',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showLetterDetail(
    BuildContext context,
    HijaiyahLetterInfo item,
    int score,
  ) {
    final isWeak = score < 70;
    final isTop = score >= 85;

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            0,
            AppSpacing.md,
            AppSpacing.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      gradient: isWeak
                          ? const LinearGradient(
                              colors: [Color(0xFFFFF7ED), Color(0xFFFFEDD5)],
                            )
                          : (isTop
                              ? const LinearGradient(
                                  colors: [Color(0xFFF0FDF4), Color(0xFFDCFCE7)],
                                )
                              : const LinearGradient(
                                  colors: [Color(0xFFEFF6FF), Color(0xFFDBEAFE)],
                                )),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isWeak
                            ? const Color(0xFFFDBA74)
                            : (isTop ? const Color(0xFF86EFAC) : const Color(0xFFBFDBFE)),
                        width: 1.5,
                      ),
                    ),
                    child: Text(
                      item.letter,
                      textDirection: TextDirection.rtl,
                      style: TextStyle(
                        fontFamily: 'LPMQIsepMisbah',
                        fontFamilyFallback: const [
                          'Noto Naskh Arabic',
                          'Amiri',
                        ],
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: isWeak
                            ? const Color(0xFFEA580C)
                            : (isTop ? const Color(0xFF059669) : const Color(0xFF1A56FF)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              'Huruf ${item.name} (${item.letter})',
                              style: const TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: isWeak
                                    ? const Color(0xFFFFF7ED)
                                    : (isTop
                                        ? const Color(0xFFF0FDF4)
                                        : const Color(0xFFEFF6FF)),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: isWeak
                                      ? const Color(0xFFFFEDD5)
                                      : (isTop
                                          ? const Color(0xFFDCFCE7)
                                          : const Color(0xFFDBEAFE)),
                                ),
                              ),
                              child: Text(
                                isWeak
                                    ? '$score% (Evaluasi)'
                                    : (isTop ? '$score% (Mahir)' : '$score% (Sedang)'),
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: isWeak
                                      ? const Color(0xFFEA580C)
                                      : (isTop
                                          ? const Color(0xFF059669)
                                          : const Color(0xFF1A56FF)),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          item.makhrajDetail,
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12,
                            color: Color(0xFF64748B),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (item.tip != null) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF7ED),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFFFEDD5)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.lightbulb_outline_rounded,
                        size: 16,
                        color: Color(0xFFEA580C),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          item.tip!,
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF7C2D12),
                            height: 1.45,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
              ],
              SizedBox(
                width: double.infinity,
                height: 44,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF1A56FF),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 0,
                  ),
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    context.go('/practice');
                  },
                  icon: const Icon(Icons.arrow_forward_rounded, size: 16),
                  label: Text(
                    'Latih Huruf ${item.letter} Sekarang',
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ThresholdBadge extends StatelessWidget {
  const _ThresholdBadge({
    required this.dotColor,
    required this.label,
    required this.count,
    required this.textColor,
  });

  final Color dotColor;
  final String label;
  final String count;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            color: dotColor,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 5),
        Text(
          '$label: ',
          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: Color(0xFF64748B),
          ),
        ),
        Text(
          count,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: textColor,
          ),
        ),
      ],
    );
  }
}

class _CategoryPill extends StatelessWidget {
  const _CategoryPill({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFF1A56FF)
              : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected
                ? const Color(0xFF1A56FF)
                : const Color(0xFFE2E8F0),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 11,
            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
            color: isSelected ? Colors.white : const Color(0xFF64748B),
          ),
        ),
      ),
    );
  }
}

class _LetterTile extends StatelessWidget {
  const _LetterTile({
    required this.item,
    required this.score,
    required this.isFocus,
    required this.isInspected,
    required this.onTap,
  });

  final HijaiyahLetterInfo item;
  final int score;
  final bool isFocus;
  final bool isInspected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isWeak = score < 70;
    final isTop = score >= 85;

    final Color bgColor;
    final Color borderColor;
    final Color textColor;
    final Color scoreColor;

    if (isWeak) {
      bgColor = const Color(0xFFFFF7ED);
      borderColor = const Color(0xFFFDBA74);
      textColor = const Color(0xFFEA580C);
      scoreColor = const Color(0xFFC2410C);
    } else if (isTop) {
      bgColor = const Color(0xFFF0FDF4);
      borderColor = const Color(0xFF86EFAC);
      textColor = const Color(0xFF15803D);
      scoreColor = const Color(0xFF15803D);
    } else {
      bgColor = const Color(0xFFEFF6FF);
      borderColor = const Color(0xFFBFDBFE);
      textColor = const Color(0xFF1D4ED8);
      scoreColor = const Color(0xFF1D4ED8);
    }

    final isHighlighted = isInspected || isFocus;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isHighlighted ? const Color(0xFF1A56FF) : borderColor,
            width: isHighlighted ? 2.0 : 1.0,
          ),
          boxShadow: isHighlighted
              ? [
                  BoxShadow(
                    color: const Color(0xFF1A56FF).withValues(alpha: 0.25),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 1),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Expanded(
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    item.letter,
                    style: TextStyle(
                      fontFamily: 'LPMQIsepMisbah',
                      fontFamilyFallback: const ['Noto Naskh Arabic', 'Amiri'],
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: textColor,
                      height: 1.0,
                    ),
                  ),
                ),
              ),
            ),
            Text(
              '$score%',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 9,
                fontWeight: isWeak || isTop ? FontWeight.w900 : FontWeight.w700,
                color: scoreColor,
                height: 1.0,
              ),
            ),
            const SizedBox(height: 2),
          ],
        ),
      ),
    );
  }
}
