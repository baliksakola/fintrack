import 'package:fintrack/core/security/app_lock_gate.dart';
import 'package:fintrack/core/security/pin_lock_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('setup asks twice and submits after the sixth digit', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final sent = <String>[];
    await tester.pumpWidget(MaterialApp(
      home: PinLockView(
        setup: true,
        busy: false,
        onSubmit: (pin, confirm) async => sent.add('$pin/$confirm'),
      ),
    ));

    Future<void> type(String digits) async {
      for (final digit in digits.split('')) {
        await tester.ensureVisible(find.text(digit));
        await tester.tap(find.text(digit));
        await tester.pump();
      }
    }

    await type('123456');
    expect(find.text('Ulangi PIN'), findsOneWidget);
    expect(sent, isEmpty);
    await type('123456');
    expect(sent, ['123456/123456']);
    expect(tester.takeException(), isNull);
  });

  test('app locks only after more than 30 seconds away', () {
    final left = DateTime(2026, 12, 7, 12);
    expect(shouldLockAfter(left, left.add(const Duration(seconds: 30))), false);
    expect(shouldLockAfter(left, left.add(const Duration(seconds: 31))), true);
    expect(shouldLockAfter(left, left.subtract(const Duration(minutes: 1))), true);
  });
}
