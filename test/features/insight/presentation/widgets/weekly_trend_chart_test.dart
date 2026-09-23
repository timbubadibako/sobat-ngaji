import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sobat_ngaji/features/insight/domain/entities/weekly_insight.dart';
import 'package:sobat_ngaji/features/insight/presentation/widgets/weekly_trend_chart.dart';

void main() {
  testWidgets('renders score and weekday for an active trend day', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: WeeklyTrendChart(
            values: [
              TrendDay(
                date: DateTime(2026, 7, 17),
                score: 93,
                sessionCount: 3,
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('93'), findsOneWidget);
    expect(find.text('Jum'), findsOneWidget);

    final bar = tester.widget<SizedBox>(
      find.byWidgetPredicate(
        (widget) => widget is SizedBox && widget.width == 18,
      ),
    );
    expect(bar.height, greaterThan(0));
  });
}
