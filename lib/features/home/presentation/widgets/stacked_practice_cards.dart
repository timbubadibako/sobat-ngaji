import 'package:flutter/material.dart';

import '../../../../app/theme.dart';
import '../../domain/entities/home_summary.dart';

class PracticeCardItem {
  const PracticeCardItem({
    required this.id,
    required this.category,
    required this.title,
    required this.subtitle,
    required this.phonemes,
    required this.duration,
    required this.isHighPriority,
    this.drillArabic = '',
    this.drillLatin = '',
    this.score,
    this.frontGradient,
    this.backGradient,
    this.shadowColor,
  });

  final String id;
  final String category;
  final String title;
  final String subtitle;
  final List<String> phonemes;
  final String duration;
  final bool isHighPriority;
  final String drillArabic;
  final String drillLatin;
  final int? score;
  final Gradient? frontGradient;
  final Gradient? backGradient;
  final Color? shadowColor;
}

/// 3D Stacked Practice Cards with infinite cycling and interactive swipe/dismiss.
class StackedPracticeCards extends StatefulWidget {
  const StackedPracticeCards({
    required this.dailyQira,
    required this.continuePractice,
    required this.onStartPractice,
    this.onOpenDetail,
    this.allCards,
    this.height,
    super.key,
  });

  final DailyQira dailyQira;
  final ContinuePractice? continuePractice;
  final ValueChanged<PracticeCardItem> onStartPractice;
  final ValueChanged<PracticeCardItem>? onOpenDetail;
  final List<PracticeCardItem>? allCards;
  final double? height;

  @override
  State<StackedPracticeCards> createState() => _StackedPracticeCardsState();
}

class _StackedPracticeCardsState extends State<StackedPracticeCards>
    with SingleTickerProviderStateMixin {
  late List<PracticeCardItem> _items;
  Offset _dragOffset = Offset.zero;
  bool _isDragging = false;
  late final AnimationController _entranceController;

  @override
  void initState() {
    super.initState();
    _initCards();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..forward();
  }

  @override
  void dispose() {
    _entranceController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(StackedPracticeCards oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.dailyQira != oldWidget.dailyQira ||
        widget.continuePractice != oldWidget.continuePractice ||
        widget.allCards != oldWidget.allCards) {
      _initCards();
    }
  }

  void _initCards() {
    if (widget.allCards != null && widget.allCards!.isNotEmpty) {
      _items = List.from(widget.allCards!);
      return;
    }

    final hasContinue = widget.continuePractice != null;
    final continueItem = widget.continuePractice;

    // Zigzag High-Contrast Palette (Cool <-> Warm alternate, zero adjacent collisions)
    // 1. Biru -> 2. Jingga -> 3. Hijau -> 4. Pink Muda -> 5. Ungu -> 6. Merah
    _items = [
      // 1. Biru (Electric Cobalt - Cool)
      PracticeCardItem(
        id: continueItem?.practiceId ?? widget.dailyQira.practiceItemId ?? 'c1',
        category: hasContinue ? 'CONTINUE LEARNING' : 'TARGET HARI INI',
        title: hasContinue
            ? '${continueItem?.surahName ?? widget.dailyQira.surahName}\n${continueItem?.ayahLabel ?? widget.dailyQira.ayahLabel}'
            : 'Latihan Makhraj\nHuruf ص & ڠ',
        subtitle: hasContinue
            ? 'Skor terakhir: ${continueItem?.lastMatch}% • Rekam ulang'
            : '${widget.dailyQira.surahName} ${widget.dailyQira.ayahLabel} • Target 90% Kelancaran',
        phonemes: const ['ص', 'ڠ', 'ض'],
        duration: '5 Menit',
        isHighPriority: true,
        drillArabic: 'صَ - صِ - صُ - بَصْ',
        drillLatin: 'Sho - Shi - Shu - Bash',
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

      // 2. Jingga (Electric Sunset Amber - Warm) -> Kontras tajam terhadap Biru
      const PracticeCardItem(
        id: 'c2',
        category: 'TAHSIN HARAKAT',
        title: 'Mad Wajib Muttasil\nSurah An-Nasr',
        subtitle: 'Ayat 1–3 • Panjang 4–5 harakat presisi',
        phonemes: ['و', 'ي', 'ا'],
        duration: '4 Menit',
        isHighPriority: false,
        drillArabic: 'جَآءَ نَصْرُ اللّٰهِ',
        drillLatin: 'Jaaa-a Nashrullooh',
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

      // 3. Hijau (Vibrant Emerald / Mint - Cool) -> Kontras terhadap Jingga
      const PracticeCardItem(
        id: 'c3',
        category: 'LATIHAN MAKHRAJ',
        title: 'Makhraj Al-Halq\nHuruf ح & خ',
        subtitle: 'At-Tin 1–8 • Fokus getaran tenggorokan',
        phonemes: ['ح', 'خ', 'ع'],
        duration: '3 Menit',
        isHighPriority: false,
        drillArabic: 'حَ - حِ - حُ - بَحْ',
        drillLatin: 'Ha - Hi - Hu - Bah',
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

      // 4. Pinkeu Muda (Soft Candy Pastel Pink - Warm & Bright) -> Kontras terhadap Hijau
      const PracticeCardItem(
        id: 'c4',
        category: 'TILAWAH MANDIRI',
        title: 'Ghunnah & Ikhfa\nSurah Al-Falaq',
        subtitle: 'Ayat 1–5 • Tempo konsisten & stabil',
        phonemes: ['ن', 'م', 'س'],
        duration: '6 Menit',
        isHighPriority: true,
        drillArabic: 'مِن شَرِّ مَا خَلَقَ',
        drillLatin: 'Ming syarri maa kholaq',
        score: 88,
        frontGradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFF472B6), Color(0xFFEC4899)], // Pink muda pastel segar
        ),
        backGradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xD9F9A8D4), // Soft candy blush
            Color(0xB3F472B6),
          ],
        ),
        shadowColor: Color(0xFFEC4899),
      ),

      // 5. Ungu (Royal Violet - Cool Deep) -> Kontras terhadap Pink Muda
      const PracticeCardItem(
        id: 'c5',
        category: 'DAILY QIRA',
        title: 'Kelancaran Tartil\nSurah Al-Fatihah',
        subtitle: 'Ayat 1–7 • Sinkronisasi Waqaf & Ibtida',
        phonemes: ['ق', 'ط', 'د'],
        duration: '4 Menit',
        isHighPriority: false,
        drillArabic: 'اِهْدِنَا الصِّرَاطَ الْمُسْتَقِيْمَ',
        drillLatin: 'Ihdinash-shiroothol mustaqiim',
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

      // 6. Merah (Bold Crimson - Warm) -> Kontras terhadap Ungu & Biru pembuka
      const PracticeCardItem(
        id: 'c6',
        category: 'EVALUASI AKUSTIK',
        title: 'Qalqalah Kubra\nSurah Al-Ikhlas',
        subtitle: 'Ayat 1–4 • Pantulan tajam di waqaf',
        phonemes: ['ب', 'ج', 'د'],
        duration: '5 Menit',
        isHighPriority: true,
        drillArabic: 'قُلْ هُوَ اللّٰهُ أَحَدٌ ۚ',
        drillLatin: 'Qul huwalloohu ahad',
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

  void _cycleNextCard() {
    if (_items.isEmpty) return;
    setState(() {
      final dismissed = _items.removeAt(0);
      _items.add(dismissed);
      _dragOffset = Offset.zero;
      _isDragging = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_items.isEmpty) {
      return const SizedBox.shrink();
    }

    final topItem = _items[0];
    final secondItem = _items.length > 1 ? _items[1] : null;
    final thirdItem = _items.length > 2 ? _items[2] : null;

    final isTablet = MediaQuery.sizeOf(context).height > 900;
    final defaultCardHeight = isTablet ? 360.0 : 330.0;
    final cardHeight = widget.height != null
        ? (widget.height! - 32.0).clamp(320.0, 700.0)
        : defaultCardHeight;
    final containerHeight = widget.height ?? (cardHeight + 32);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return AnimatedBuilder(
      animation: _entranceController,
      builder: (context, _) {
        // Slow luxurious fan-out with smooth deceleration
        final fanCurve = CurvedAnimation(
          parent: _entranceController,
          curve: const Interval(0.15, 1.0, curve: Curves.easeOutQuint),
        ).value;

        // More pronounced offset and rotation angles so rear cards are clearly visible
        final thirdTilt = reduceMotion ? -0.060 : (-0.060 * fanCurve); // ~ -3.4 degrees
        final thirdY = reduceMotion ? -20.0 : (-20.0 * fanCurve);
        final secondTilt = reduceMotion ? 0.052 : (0.052 * fanCurve); // ~ +3.0 degrees
        final secondY = reduceMotion ? -10.0 : (-10.0 * fanCurve);

        final frontScale = reduceMotion
            ? 1.0
            : (0.97 +
                (0.03 *
                    CurvedAnimation(
                      parent: _entranceController,
                      curve: const Interval(0.0, 0.75, curve: Curves.easeOutQuart),
                    ).value));

        return SizedBox(
          height: containerHeight,
          width: double.infinity,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              // Layer 3 (Furthest Back Card)
              if (thirdItem != null)
                Positioned(
                  top: 10,
                  left: 0,
                  right: 0,
                  child: Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.translationValues(0.0, thirdY, 0.0)
                      ..scaleByDouble(0.94, 0.94, 1.0, 1.0)
                      ..rotateZ(thirdTilt),
                    child: _BackCardLayer(
                      gradient: thirdItem.backGradient ??
                          LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              const Color(0xFF38BDF8).withValues(alpha: 0.65),
                              const Color(0xFF1E40AF).withValues(alpha: 0.45),
                            ],
                          ),
                      borderColor: Colors.white.withValues(alpha: 0.75),
                      height: cardHeight,
                    ),
                  ),
                ),

              // Layer 2 (Middle Card)
              if (secondItem != null)
                Positioned(
                  top: 10,
                  left: 0,
                  right: 0,
                  child: Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.translationValues(0.0, secondY, 0.0)
                      ..scaleByDouble(0.97, 0.97, 1.0, 1.0)
                      ..rotateZ(secondTilt),
                    child: _BackCardLayer(
                      gradient: secondItem.backGradient ??
                          LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              const Color(0xFF2563EB).withValues(alpha: 0.85),
                              const Color(0xFF1D4ED8).withValues(alpha: 0.70),
                            ],
                          ),
                      borderColor: Colors.white.withValues(alpha: 0.60),
                      height: cardHeight,
                    ),
                  ),
                ),

              // Layer 1 (Front Active Hero Card)
              Positioned(
                top: 10,
                left: 0,
                right: 0,
                child: GestureDetector(
                  onPanStart: (_) {
                    setState(() => _isDragging = true);
                  },
                  onPanUpdate: (details) {
                    setState(() {
                      _dragOffset += details.delta;
                    });
                  },
                  onPanEnd: (details) {
                    final velocity = details.velocity.pixelsPerSecond.dx;
                    final distance = _dragOffset.dx;
                    if (distance.abs() > 120 || velocity.abs() > 700) {
                      _cycleNextCard();
                    } else {
                      setState(() {
                        _dragOffset = Offset.zero;
                        _isDragging = false;
                      });
                    }
                  },
                  child: AnimatedContainer(
                    duration: _isDragging
                        ? Duration.zero
                        : const Duration(milliseconds: 260),
                    curve: Curves.easeOutBack,
                    transform: Matrix4.translationValues(
                      _dragOffset.dx,
                      _dragOffset.dy * 0.4,
                      0.0,
                    )
                      ..scaleByDouble(frontScale, frontScale, 1.0, 1.0)
                      ..rotateZ((_dragOffset.dx / 300) * 0.18),
                    child: _FrontHeroCard(
                      item: topItem,
                      height: cardHeight,
                      onStart: () => widget.onStartPractice(topItem),
                      onOpenDetail: () => (widget.onOpenDetail ?? widget.onStartPractice)(topItem),
                      onSkip: _cycleNextCard,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _BackCardLayer extends StatelessWidget {
  const _BackCardLayer({
    required this.gradient,
    required this.borderColor,
    required this.height,
  });

  final Gradient gradient;
  final Color borderColor;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(36),
        border: Border.all(color: borderColor, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1A56FF).withValues(alpha: 0.25),
            blurRadius: 28,
            offset: const Offset(0, 10),
          ),
          const BoxShadow(
            color: Color(0x140F172A),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
    );
  }
}

class _FrontHeroCard extends StatelessWidget {
  const _FrontHeroCard({
    required this.item,
    required this.onStart,
    required this.onOpenDetail,
    required this.onSkip,
    required this.height,
  });

  final PracticeCardItem item;
  final VoidCallback onStart;
  final VoidCallback onOpenDetail;
  final VoidCallback onSkip;
  final double height;

  @override
  Widget build(BuildContext context) {
    final cardGradient = item.frontGradient ??
        const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF1A56FF), // Electric Cobalt
            Color(0xFF0038E0), // Deep Cobalt
          ],
        );
    final cardShadow = item.shadowColor ?? const Color(0xFF1A56FF);

    return Container(
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
      decoration: BoxDecoration(
        gradient: cardGradient,
        borderRadius: BorderRadius.circular(36),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.35),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: cardShadow.withValues(alpha: 0.45),
            blurRadius: 36,
            offset: const Offset(0, 18),
          ),
          const BoxShadow(
            color: Color(0x1F0F172A),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // 1. Top Bar: Category Chip, Phonemes, and Direct Action Button
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Category Chip
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x1F000000),
                        blurRadius: 8,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Text(
                    item.category,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      color: Color(0xFF1A56FF),
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),

              // Right Actions: Time Chip & Open Detail Arrow Button
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.schedule_rounded,
                          size: 12,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          item.duration,
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            color: Colors.white,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  GestureDetector(
                    onTap: onOpenDetail,
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.22),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.4),
                          width: 1.2,
                        ),
                      ),
                      child: const Icon(
                        Icons.arrow_forward_rounded,
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),

          // 2. Middle Content: Surah Metadata, Centered Elegant Quran Verse & Translation
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Surah Name & Ayah Badge Header
              GestureDetector(
                onTap: onOpenDetail,
                behavior: HitTestBehavior.opaque,
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.title.replaceAll('\n', ' • '),
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.2,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 11,
                      color: Colors.white.withValues(alpha: 0.7),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Arabic Quranic Focus Showcase (Spacious, Central, High Legibility)
              if (item.drillArabic.isNotEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        item.drillArabic,
                        textAlign: TextAlign.center,
                        textDirection: TextDirection.rtl,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'LPMQIsepMisbah',
                          fontFamilyFallback: ['Noto Naskh Arabic', 'Amiri'],
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          height: 1.5,
                        ),
                      ),
                      if (item.drillLatin.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          item.drillLatin,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12,
                            fontStyle: FontStyle.italic,
                            fontWeight: FontWeight.w500,
                            color: Colors.white.withValues(alpha: 0.92),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              const SizedBox(height: 8),

              // Subtitle & Focus indicator
              Row(
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(
                      color: AppColors.pistachio,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.pistachio,
                          blurRadius: 6,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      item.subtitle,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        color: Colors.white.withValues(alpha: 0.85),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
          ),

          // 3. Action Slider + Skip / Cycle button
          Row(
            children: [
              Expanded(
                child: _SlideToRecordTrack(onTrigger: onStart),
              ),
              const SizedBox(width: 10),
              GestureDetector(
                onTap: onSkip,
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Color(0x26000000),
                        blurRadius: 12,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.skip_next_rounded,
                    color: Color(0xFF1A56FF),
                    size: 26,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Interactive Swipe Slider to trigger recording
class _SlideToRecordTrack extends StatefulWidget {
  const _SlideToRecordTrack({required this.onTrigger});

  final VoidCallback onTrigger;

  @override
  State<_SlideToRecordTrack> createState() => _SlideToRecordTrackState();
}

class _SlideToRecordTrackState extends State<_SlideToRecordTrack> {
  double _dragX = 0;
  static const double _trackHeight = 52.0;
  static const double _knobSize = 44.0;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxDrag = constraints.maxWidth - _knobSize - 8.0;
        final progress = maxDrag > 0 ? (_dragX / maxDrag).clamp(0.0, 1.0) : 0.0;
        final fillWidth = _knobSize + 8.0 + _dragX;

        return Container(
          height: _trackHeight,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.35),
            ),
          ),
          child: Stack(
            alignment: Alignment.centerLeft,
            children: [
              // 1. Dynamic Expanding Pill Fill (Leaves filled glowing trail as knob is dragged)
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: fillWidth,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [
                        AppColors.pistachio.withValues(alpha: 0.35),
                        AppColors.pistachio.withValues(alpha: 0.90),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.pistachio.withValues(alpha: 0.40 * progress),
                        blurRadius: 14,
                        offset: const Offset(2, 0),
                      ),
                    ],
                  ),
                ),
              ),

              // 2. Slide Prompt Label (Fades out smoothly as knob advances)
              Center(
                child: Padding(
                  padding: const EdgeInsets.only(left: 36),
                  child: Opacity(
                    opacity: (1.0 - (progress * 1.6)).clamp(0.0, 1.0),
                    child: const Text(
                      'Geser untuk Rekam  ›››',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                ),
              ),

              // 3. Draggable Knob
              Positioned(
                left: 4.0 + _dragX,
                child: GestureDetector(
                  onHorizontalDragUpdate: (details) {
                    setState(() {
                      _dragX = (_dragX + details.delta.dx).clamp(0.0, maxDrag);
                    });
                  },
                  onHorizontalDragEnd: (details) {
                    if (_dragX >= maxDrag * 0.75) {
                      widget.onTrigger();
                    }
                    setState(() {
                      _dragX = 0;
                    });
                  },
                  child: Container(
                    width: _knobSize,
                    height: _knobSize,
                    decoration: BoxDecoration(
                      color: AppColors.pistachio,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.pistachio.withValues(alpha: 0.5),
                          blurRadius: 12,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.mic_rounded,
                      color: Color(0xFF0F172A),
                      size: 24,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
