import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mafia_pass_and_play/widgets/hold_to_reveal.dart';

void main() {
  testWidgets('HoldToReveal cancels on early release and completes on full hold',
      (tester) async {
    var completed = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: HoldToReveal(
              label: 'Hold',
              holdDuration: const Duration(milliseconds: 600),
              onCompleted: () => completed++,
            ),
          ),
        ),
      ),
    );

    final center = tester.getCenter(find.byType(HoldToReveal));

    // Early release after 250ms should not trigger completion.
    final g1 = await tester.startGesture(center);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    await g1.up();
    await tester.pumpAndSettle();
    expect(completed, 0);

    // Full hold >= 600ms triggers completion once.
    final g2 = await tester.startGesture(center);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    await g2.up();
    await tester.pumpAndSettle();
    expect(completed, 1);
  });
}
