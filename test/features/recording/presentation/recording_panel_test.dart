import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sobat_ngaji/features/recording/presentation/widgets/recording_panel.dart';

void main() {
  testWidgets('release without downward drag finishes recording', (tester) async {
    var stopped = 0;
    var cancelled = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RecordButton(
            isRecording: true,
            enabled: true,
            onPressStart: () {},
            onPressEnd: () => stopped++,
            onCancel: () => cancelled++,
          ),
        ),
      ),
    );

    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(const ValueKey('recording-main-action'))),
    );
    await gesture.up();

    expect(stopped, 1);
    expect(cancelled, 0);
  });

  testWidgets('dragging down past threshold cancels recording', (tester) async {
    var stopped = 0;
    var cancelled = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RecordButton(
            isRecording: true,
            enabled: true,
            onPressStart: () {},
            onPressEnd: () => stopped++,
            onCancel: () => cancelled++,
          ),
        ),
      ),
    );

    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(const ValueKey('recording-main-action'))),
    );
    await gesture.moveBy(const Offset(0, 80));
    await tester.pump();
    expect(find.text('Lepas untuk batalkan'), findsOneWidget);
    await gesture.up();

    expect(cancelled, 1);
    expect(stopped, 0);
  });
}
