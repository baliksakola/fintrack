import 'package:fintrack/core/input/rupiah_input_formatter.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

TextEditingValue _value(String text, [int? cursor]) => TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: cursor ?? text.length),
    );

void main() {
  const formatter = RupiahInputFormatter();

  test('adds thousand separators', () {
    expect(formatThousands(0), '0');
    expect(formatThousands(999), '999');
    expect(formatThousands(1500000), '1.500.000');
    expect(formatThousands(-25000), '-25.000');
    final result = formatter.formatEditUpdate(_value('150'), _value('1500'));
    expect(result.text, '1.500');
    expect(result.selection.end, 5);
  });

  test('keeps the cursor when typing in the middle', () {
    final result =
        formatter.formatEditUpdate(_value('1.000', 1), _value('15.000', 2));
    expect(result.text, '15.000');
    expect(result.selection.end, 2);
  });

  test('backspace on a separator removes the digit before it', () {
    final result =
        formatter.formatEditUpdate(_value('12.345', 3), _value('12345', 2));
    expect(result.text, '1.345');
    expect(result.selection.end, 1);
  });

  test('formatted text parses back to the same amount', () {
    final text = formatter.formatEditUpdate(_value(''), _value('17957260')).text;
    expect(int.parse(text.replaceAll('.', '')), 17957260);
  });
}
