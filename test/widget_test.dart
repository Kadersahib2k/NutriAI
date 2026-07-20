import 'package:flutter_test/flutter_test.dart';
import 'package:nutri_ai/main.dart';

void main() {
  testWidgets('App launch and splash screen smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const MyApp());

    // Verify that our splash screen text is shown.
    expect(find.text('Splash Screen'), findsOneWidget);
  });
}
