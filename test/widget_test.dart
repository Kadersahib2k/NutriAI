import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nutri_ai/main.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('App launch and splash screen smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const MyApp());

    // Verify that our splash screen text is shown.
    expect(find.text('NutriAI'), findsOneWidget);

    // Let any pending timers/initialization run to completion
    await tester.pump(const Duration(seconds: 5));
  });
}


