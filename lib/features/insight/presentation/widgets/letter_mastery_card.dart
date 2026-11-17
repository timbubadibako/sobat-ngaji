import 'package:flutter/material.dart';

import '../../../../app/theme.dart';
import '../../domain/entities/weekly_insight.dart';

/// Letter mastery list in Neo-Glassy style with branded progress bars.
class LetterMasteryCard extends StatelessWidget {
  const LetterMasteryCard({
    required this.focusLetter,
    required this.mastery,
    super.key,
  });

  final String focusLetter;
  final List<LetterMastery> mastery;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.94),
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
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: const Color(0xFFEA580C).withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(
                    color: const Color(0xFFEA580C).withValues(alpha: 0.18),
                  ),
                ),
                child: const Icon(
                  Icons.track_changes_rounded,
                  color: Color(0xFFEA580C),
                  size: 19,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Penguasaan Makhraj Huruf',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                    letterSpacing: -0.2,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFEA580C).withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: const Color(0xFFEA580C).withValues(alpha: 0.18),
                  ),
                ),
                child: Text(
                  'Fokus: $focusLetter',
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFFEA580C),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          for (final item in mastery)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _LetterMasteryBar(item: item),
            ),
        ],
      ),
    );
  }
}

class _LetterMasteryBar extends StatelessWidget {
  const _LetterMasteryBar({required this.item});

  final LetterMastery item;

  @override
  Widget build(BuildContext context) {
    final score = item.score;
    final isWeak = score < 70;
    final primaryColor = isWeak ? const Color(0xFFEA580C) : const Color(0xFF1A56FF);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isWeak
              ? const Color(0xFFFED7AA)
              : const Color(0xFFE2E8F0),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: isWeak
                  ? const LinearGradient(
                      colors: [Color(0xFFFFF7ED), Color(0xFFFFEDD5)],
                    )
                  : const LinearGradient(
                      colors: [Color(0xFFEFF6FF), Color(0xFFDBEAFE)],
                    ),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isWeak ? const Color(0xFFFDBA74) : const Color(0xFFBFDBFE),
              ),
            ),
            child: Text(
              item.letter,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'LPMQIsepMisbah',
                fontFamilyFallback: const ['Noto Naskh Arabic', 'Amiri'],
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: primaryColor,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Huruf ${item.letter}',
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    Text(
                      '$score%',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: primaryColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: SizedBox(
                    height: 6,
                    child: LinearProgressIndicator(
                      value: (score / 100).clamp(0.0, 1.0),
                      backgroundColor: const Color(0xFFE2E8F0),
                      valueColor: AlwaysStoppedAnimation(primaryColor),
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
}
