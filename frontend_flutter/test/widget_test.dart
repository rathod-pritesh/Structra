import 'package:flutter_test/flutter_test.dart';
import 'package:structra/main.dart';

void main() {
  testWidgets('Structra splash and login smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const StructraApp());
    expect(find.text('STRUCTRA'), findsOneWidget);

    await tester.tap(find.text('Skip →'));
    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsOneWidget);
  });
}
