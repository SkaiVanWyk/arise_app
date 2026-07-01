import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:arise_app/main.dart';
import 'package:arise_app/providers/player_provider.dart';

void main() {
  testWidgets('App initialization test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => PlayerProvider()),
        ],
        child: const SoloLevelingSystem(),
      ),
    );

    // Verify SoloLevelingSystem is present.
    expect(find.byType(SoloLevelingSystem), findsOneWidget);

    // Let any delayed initialization timers (e.g. popups) settle
    await tester.pump(const Duration(seconds: 3));

    // Clean up pending timers by disposing provider
    await tester.pumpWidget(const SizedBox());
  });
}
