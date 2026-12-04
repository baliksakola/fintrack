import 'package:flutter/services.dart';

/// Memberi titik ribuan: "1500000" menjadi "1.500.000".
String formatThousands(Object value) {
  final raw = value.toString();
  final negative = raw.startsWith('-');
  final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
  final out = StringBuffer(negative ? '-' : '');
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) out.write('.');
    out.write(digits[i]);
  }
  return out.toString();
}

class RupiahInputFormatter extends TextInputFormatter {
  const RupiahInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var text = newValue.text;
    var cursor = newValue.selection.end;
    if (cursor < 0 || cursor > text.length) cursor = text.length;

    // Menghapus titik berarti menghapus angka di depannya.
    if (oldValue.selection.isCollapsed &&
        text.length == oldValue.text.length - 1 &&
        cursor > 0 &&
        cursor < oldValue.text.length &&
        oldValue.text[cursor] == '.') {
      text = text.substring(0, cursor - 1) + text.substring(cursor);
      cursor -= 1;
    }

    final formatted = formatThousands(text);
    final wanted = text.substring(0, cursor).replaceAll('.', '').length;
    var offset = 0;
    var seen = 0;
    while (offset < formatted.length && seen < wanted) {
      if (formatted[offset] != '.') seen++;
      offset++;
    }
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: offset),
    );
  }
}
