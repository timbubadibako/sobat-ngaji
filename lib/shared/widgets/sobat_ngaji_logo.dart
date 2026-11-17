import 'package:flutter/material.dart';

/// Bespoke Monogram Logo for Sobat Ngaji.
/// Fuses Arabic Shod (ص - Shobat) and Pegon/Jawi Nga (ڠ - Ngaji, U+06A0)
/// in Reem Kufi geometric typography with Neo-Studio Volt & Cobalt aesthetics.
class SobatNgajiLogo extends StatelessWidget {
  const SobatNgajiLogo({
    super.key,
    this.size = 64,
    this.showLabel = false,
    this.showTagline = false,
    this.borderRadius,
    this.variant = SobatNgajiLogoVariant.neoStudio,
    this.showAcousticRings = false,
  });

  final double size;
  final bool showLabel;
  final bool showTagline;
  final double? borderRadius;
  final SobatNgajiLogoVariant variant;
  final bool showAcousticRings;

  @override
  Widget build(BuildContext context) {
    final emblem = _buildEmblem(context);

    if (!showLabel) {
      return emblem;
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        emblem,
        const SizedBox(height: 12),
        _buildBrandText(context),
      ],
    );
  }

  Widget _buildEmblem(BuildContext context) {
    final isNeo = variant == SobatNgajiLogoVariant.neoStudio;
    final isKemenag = variant == SobatNgajiLogoVariant.kemenagEmerald;

    // Dimensions: geometric crisp profile selected in Studio (Reem Kufi)
    final radius = borderRadius ?? (size * 0.08); // Sleek modern subtle bevel (~8%)
    final fontSize = size * 0.46;

    // Color theme
    final List<Color> gradientColors = isNeo
        ? const [Color(0xFF1E45FB), Color(0xFF0F32D9)] // Pure Electric Cobalt
        : isKemenag
            ? const [Color(0xFF0F5A38), Color(0xFF083320)] // Kemenag Green
            : const [Color(0xFF17161B), Color(0xFF09090B)]; // Midnight Carbon

    final Color borderColor = isNeo
        ? const Color(0xFFCDF22B) // Volt Lime border
        : isKemenag
            ? const Color(0xFFC5A059) // Kemenag Gold
            : const Color(0xFF334155);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradientColors,
        ),
        border: Border.all(color: borderColor, width: (size * 0.018).clamp(1.2, 3.0)),
        boxShadow: [
          // Ambient soft elevation
          BoxShadow(
            color: (isNeo ? const Color(0xFF1E45FB) : const Color(0xFF0F5A38))
                .withValues(alpha: 0.4),
            blurRadius: size * 0.2,
            offset: Offset(0, size * 0.06),
          ),
          // Subtle Volt Lime contour glow
          if (isNeo)
            BoxShadow(
              color: const Color(0xFFCDF22B).withValues(alpha: 0.35),
              blurRadius: 8,
              spreadRadius: 0,
            ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Optional acoustic formant ring
          if (showAcousticRings)
            CustomPaint(
              size: Size(size, size),
              painter: _WaveRingPainter(
                color: isNeo ? const Color(0xFFCDF22B) : const Color(0xFFC5A059),
              ),
            ),

          // Core Arabic Calligraphic Monogram: صـڠ in Reem Kufi
          Center(
            child: Padding(
              padding: EdgeInsets.only(bottom: size * 0.02),
              child: Text(
                'صـڠ', // Connected ligature: Shod + final Nga
                textAlign: TextAlign.center,
                textDirection: TextDirection.rtl,
                style: TextStyle(
                  fontFamily: 'Reem Kufi',
                  fontFamilyFallback: const [
                    'Noto Sans Arabic',
                    'Cairo',
                    'Amiri',
                    'Arial',
                  ],
                  fontSize: fontSize,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                  letterSpacing: -0.5,
                  shadows: [
                    Shadow(
                      color: isNeo
                          ? const Color(0xFFCDF22B).withValues(alpha: 0.5)
                          : const Color(0xFFC5A059).withValues(alpha: 0.5),
                      blurRadius: 6,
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

  Widget _buildBrandText(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Sobat',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: Color(0xFF1E293B),
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(width: 5),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFF1E45FB),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Text(
                'Ngaji',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFFCDF22B), // Volt Lime
                  letterSpacing: -0.4,
                ),
              ),
            ),
          ],
        ),
        if (showTagline) ...[
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: const Color(0xFF1E45FB).withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              'صـڠ • AI Koreksi Makhraj & Tilawah',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1E45FB),
                letterSpacing: 0.1,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

enum SobatNgajiLogoVariant {
  neoStudio,
  kemenagEmerald,
  darkCarbon,
}

class _WaveRingPainter extends CustomPainter {
  const _WaveRingPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final paint = Paint()
      ..color = color.withValues(alpha: 0.18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    canvas.drawCircle(center, size.width * 0.38, paint);
    paint.color = color.withValues(alpha: 0.09);
    canvas.drawCircle(center, size.width * 0.44, paint);
  }

  @override
  bool shouldRepaint(covariant _WaveRingPainter oldDelegate) =>
      oldDelegate.color != color;
}
