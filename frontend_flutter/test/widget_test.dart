import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:structra/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async => null);
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  testWidgets('Structra splash and login smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const StructraApp());
    expect(find.text('STRUCTRA'), findsOneWidget);

    await tester.tap(find.text('Skip →'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Welcome back'), findsOneWidget);
  });
}
