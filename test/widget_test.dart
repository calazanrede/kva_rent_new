import 'package:flutter_test/flutter_test.dart';
import 'package:kva_rent/main.dart';

void main() {
  testWidgets('Smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const KvaRentApp());

    // Verify that 'Hello World' is displayed.
    expect(find.text('Hello World'), findsOneWidget);
  });
}