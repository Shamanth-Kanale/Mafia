import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mafia_pass_and_play/providers/settings_provider.dart';
import 'package:mafia_pass_and_play/screens/handoff_screen.dart';
import 'package:mafia_pass_and_play/services/storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('HandoffScreen blocks back navigation with PopScope', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final storage = StorageService(prefs);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [storageServiceProvider.overrideWithValue(storage)],
        child: MaterialApp(
          home: HandoffScreen(
            playerName: 'Alice',
            stepLabel: 'Night 1',
            actionLabel: 'Hold',
            onUnlock: () {},
          ),
        ),
      ),
    );

    final popScope = tester.widget<PopScope>(find.byType(PopScope));
    expect(popScope.canPop, isFalse);
    expect(find.text('Are you Alice?'), findsOneWidget);
  });
}
