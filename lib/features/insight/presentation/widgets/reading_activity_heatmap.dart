import 'package:flutter/material.dart';

import '../../../../app/theme.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../domain/entities/weekly_insight.dart';

class ReadingActivityHeatmap extends StatefulWidget {
  const ReadingActivityHeatmap({required this.days, super.key});

  final List<ActivityDay> days;

  @override
  State<ReadingActivityHeatmap> createState() => _ReadingActivityHeatmapState();
}

class _ReadingActivityHeatmapState extends State<ReadingActivityHeatmap> {
  bool _monthly = true;

  @override
  Widget build(BuildContext context) {
    final visibleDays = _monthly
        ? widget.days.takeLast(28)
        : widget.days.takeLast(7);

    return AppCard(
      borderColor: AppColors.line,
      elevation: AppElevation.level1,
      shadowColor: AppColors.ink.withValues(alpha: 0.10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Aktivitas membaca',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: false, label: Text('Minggu')),
                  ButtonSegment(value: true, label: Text('Bulan')),
                ],
                selected: {_monthly},
                showSelectedIcon: false,
                onSelectionChanged: (value) {
                  setState(() => _monthly = value.first);
                },
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              for (final label in ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'])
                Expanded(child: Text(label, textAlign: TextAlign.center)),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          if (visibleDays.isEmpty)
            const SizedBox(
              height: 56,
              child: Center(child: Text('Belum ada aktivitas tercatat.')),
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: visibleDays.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                crossAxisSpacing: 6,
                mainAxisSpacing: 6,
                childAspectRatio: 1,
              ),
              itemBuilder: (context, index) {
                final day = visibleDays[index];
                return Semantics(
                  button: true,
                  label: '${day.ayahCount} ayat, skor ${day.averageScore}',
                  child: InkWell(
                    borderRadius: BorderRadius.circular(6),
                    onTap: () => _showDayDetail(context, day),
                    child: Ink(
                      decoration: BoxDecoration(
                        color: _levelColor(day.level),
                        borderRadius: BorderRadius.circular(6),
                        border: day.level == 0
                            ? Border.all(color: AppColors.line)
                            : null,
                      ),
                    ),
                  ),
                );
              },
            ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text('Sedikit', style: Theme.of(context).textTheme.labelMedium),
              const SizedBox(width: AppSpacing.xs),
              for (var level = 0; level <= 5; level++)
                Container(
                  width: 14,
                  height: 14,
                  margin: const EdgeInsets.only(left: 4),
                  decoration: BoxDecoration(
                    color: _levelColor(level),
                    borderRadius: BorderRadius.circular(3),
                    border: level == 0 ? Border.all(color: AppColors.line) : null,
                  ),
                ),
              const SizedBox(width: AppSpacing.xs),
              Text('Tinggi', style: Theme.of(context).textTheme.labelMedium),
            ],
          ),
        ],
      ),
    );
  }

  void _showDayDetail(BuildContext context, ActivityDay day) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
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
              Text(_dateLabel(day.date), style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: AppSpacing.sm),
              _DetailRow(label: 'Ayat dibaca', value: '${day.ayahCount}'),
              _DetailRow(label: 'Rata-rata skor', value: '${day.averageScore}%'),
              _DetailRow(label: 'Bacaan sangat baik', value: '${day.veryGoodCount}'),
              _DetailRow(label: 'Poin akurasi', value: day.accuracyPoints.toStringAsFixed(1)),
            ],
          ),
        ),
      ),
    );
  }

  String _dateLabel(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

  Color _levelColor(int level) => switch (level.clamp(0, 5)) {
        0 => AppColors.surfaceMuted,
        1 => const Color(0xFFDDF8EF),
        2 => const Color(0xFFA7E8D2),
        3 => const Color(0xFF63D2AE),
        4 => const Color(0xFF20A87D),
        _ => const Color(0xFF087C5B),
      };
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.xs),
        child: Row(
          children: [
            Expanded(child: Text(label)),
            Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
          ],
        ),
      );
}

extension<T> on List<T> {
  List<T> takeLast(int count) => skip(length > count ? length - count : 0).toList();
}
