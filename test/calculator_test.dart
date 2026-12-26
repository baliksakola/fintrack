import 'package:fintrack/core/input/calculator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('kali dan bagi didahulukan', () {
    expect(evaluateExpression('2000+3000×2'), 8000);
    expect(evaluateExpression('10000−9000÷3'), 7000);
    expect(evaluateExpression('5000+'), 5000);
    expect(evaluateExpression('5000÷0'), 0);
    expect(evaluateExpression('1000−5000'), 0);
    expect(evaluateExpression(''), 0);
  });

  test('tombol papan angka', () {
    expect(pressKey('', '000'), '');
    expect(pressKey('', '+'), '');
    expect(pressKey('5', '000'), '5000');
    expect(pressKey('5+', '×'), '5×');
    expect(pressKey('5+', '0'), '5+');
    expect(pressKey('50', '⌫'), '5');
    expect(pressKey('123456789012', '1'), '123456789012');
  });
}
