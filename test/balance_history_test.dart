import 'package:fintrack/core/finance/balance_history.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('saldo dihitung mundur dari saldo saat ini', () {
    final rows = balanceHistory(1000, [
      (DateTime(2026, 11, 10), 300),
      (DateTime(2026, 12, 1), -100),
    ], DateTime(2026, 12, 25), months: 3);
    expect(rows.map((r) => r.$1.month), [10, 11, 12]);
    expect(rows.map((r) => r.$2), [800, 1100, 1000]);
  });
}
