import 'package:flutter/material.dart';

/// Ornate frame mimicking the official standard Indonesian Kemenag Mushaf page.
class KemenagMushafFrame extends StatelessWidget {
  const KemenagMushafFrame({
    super.key,
    required this.surahNumber,
    required this.juzNumber,
    required this.pageNumber,
    required this.child,
  });

  final int surahNumber;
  final int juzNumber;
  final int pageNumber;
  final Widget child;

  static const Color kemenagGreen = Color(0xFF1A56FF); // Electric Cobalt
  static const Color kemenagGold = Color(0xFF38BDF8); // Cyan Neon Accent
  static const Color kemenagParchment = Colors.white;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: Colors.white,
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.06),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
          BoxShadow(
            color: kemenagGreen.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Column(
          children: [
            // Top Header: [Surah No] --- [JUZ X] --- [Page No]
            _buildTopHeader(),

            // Mushaf Frame Area with clean modern single border
            Expanded(
              child: Container(
                margin: const EdgeInsets.fromLTRB(10, 4, 10, 8),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: kemenagGreen.withValues(alpha: 0.15),
                    width: 1.2,
                  ),
                  color: const Color(0xFFFAFBFF),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                child: child,
              ),
            ),

            // Bottom Footer
            _buildBottomFooter(),
          ],
        ),
      ),
    );
  }

  Widget _buildTopHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Surah number pill
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
              color: kemenagGreen.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              'Surah $surahNumber',
              style: const TextStyle(
                fontFamily: 'Inter',
                fontWeight: FontWeight.w700,
                fontSize: 11,
                color: kemenagGreen,
              ),
            ),
          ),

          // Juz center banner
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            decoration: BoxDecoration(
              color: kemenagGreen,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: kemenagGreen.withValues(alpha: 0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Text(
              'JUZ $juzNumber',
              style: const TextStyle(
                fontFamily: 'Inter',
                fontWeight: FontWeight.w800,
                fontSize: 11,
                color: Colors.white,
                letterSpacing: 0.8,
              ),
            ),
          ),

          // Page number pill
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
              color: kemenagGreen.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              'Hal. $pageNumber',
              style: const TextStyle(
                fontFamily: 'Inter',
                fontWeight: FontWeight.w700,
                fontSize: 11,
                color: kemenagGreen,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomFooter() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.verified_rounded, size: 12, color: kemenagGreen.withValues(alpha: 0.7)),
          const SizedBox(width: 4),
          Text(
            'Standar Mushaf Kemenag RI',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: kemenagGreen.withValues(alpha: 0.7),
            ),
          ),
        ],
      ),
    );
  }
}
