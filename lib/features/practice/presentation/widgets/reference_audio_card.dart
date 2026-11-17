import 'package:flutter/material.dart';

import '../../../../app/theme.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../domain/entities/practice_item.dart';

/// Reference audio control in Neo-Glassy player style.
class ReferenceAudioCard extends StatelessWidget {
  const ReferenceAudioCard({
    required this.item,
    required this.isLoading,
    required this.isPlaying,
    required this.onPlay,
    super.key,
  });

  final PracticeItem item;
  final bool isLoading;
  final bool isPlaying;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    final hasAudio = item.referenceAudioUrl.isNotEmpty;
    final actionLabel = !hasAudio
        ? 'Audio belum tersedia'
        : isPlaying
            ? 'Jeda referensi'
            : 'Dengar referensi';

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.04),
            blurRadius: 14,
            offset: const Offset(0, 3),
          ),
          if (isPlaying)
            BoxShadow(
              color: const Color(0xFF1A56FF).withValues(alpha: 0.12),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
        ],
      ),
      child: Row(
        children: [
          // Play/Pause Action Button
          GestureDetector(
            onTap: isLoading || !hasAudio ? null : onPlay,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                gradient: hasAudio
                    ? const LinearGradient(
                        colors: [Color(0xFF1A56FF), Color(0xFF0038E0)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      )
                    : null,
                color: hasAudio ? null : const Color(0xFFE2E8F0),
                borderRadius: BorderRadius.circular(12),
                boxShadow: hasAudio
                    ? [
                        BoxShadow(
                          color: const Color(0xFF1A56FF).withValues(alpha: 0.28),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ]
                    : null,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  isLoading
                      ? const LoadingBars(color: Colors.white)
                      : Icon(
                          isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                          color: hasAudio ? Colors.white : const Color(0xFF94A3B8),
                          size: 20,
                        ),
                  const SizedBox(width: 8),
                  Text(
                    actionLabel,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: hasAudio ? Colors.white : const Color(0xFF94A3B8),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),

          // Track Details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${item.surahName} • Ayat ${item.ayahLabel}',
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                const Text(
                  'Syaikh Mishari Rashid',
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
    );
  }
}
