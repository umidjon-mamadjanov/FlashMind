import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flashmind/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('FlashMind home screen renders', (tester) async {
    await tester.pumpWidget(const FlashMindApp());
    await tester.pumpAndSettle();
    expect(find.text('FlashMind'), findsOneWidget);
    expect(find.text('Your library'), findsOneWidget);
    expect(find.text('No decks yet'), findsOneWidget);
  });

  testWidgets('user can create a deck', (tester) async {
    await tester.pumpWidget(const FlashMindApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('New deck'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'English');
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();
    expect(find.text('English'), findsOneWidget);
  });
}
