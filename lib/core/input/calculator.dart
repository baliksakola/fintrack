/// Hitung ekspresi papan angka, misalnya "2000+3000×2". Kali dan bagi
/// didahulukan; operator di ujung diabaikan; hasil negatif menjadi 0.
int evaluateExpression(String input) {
  var sum = 0.0;
  var term = 0.0;
  var sign = 1;
  String? pending;
  for (final match in RegExp(r'(\d+)|([+−×÷])').allMatches(input)) {
    final number = match.group(1);
    if (number != null) {
      final value = double.parse(number);
      if (pending == '×') {
        term *= value;
      } else if (pending == '÷') {
        term = value == 0 ? 0 : term / value;
      } else {
        term = value;
      }
      pending = null;
      continue;
    }
    final op = match.group(2)!;
    if (op == '+' || op == '−') {
      sum += sign * term;
      term = 0;
      sign = op == '+' ? 1 : -1;
    }
    pending = op;
  }
  final result = (sum + sign * term).round();
  return result.clamp(0, 999999999999);
}

const _operators = '+−×÷';

/// Ekspresi baru setelah tombol [key] ditekan.
String pressKey(String input, String key) {
  if (key == '⌫') {
    return input.isEmpty ? '' : input.substring(0, input.length - 1);
  }
  final endsWithOperator =
      input.isNotEmpty && _operators.contains(input[input.length - 1]);
  if (_operators.contains(key)) {
    if (input.isEmpty) return '';
    final base =
        endsWithOperator ? input.substring(0, input.length - 1) : input;
    return '$base$key';
  }
  final current = input.split(RegExp(r'[+−×÷]')).last;
  // Angka tidak diawali nol.
  if (current.isEmpty && int.parse(key) == 0) return input;
  if (current.length + key.length > 12 || input.length + key.length > 40) {
    return input;
  }
  return '$input$key';
}
