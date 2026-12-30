import 'package:flutter_test/flutter_test.dart';
import 'package:fintrack/core/finance/account_ledger.dart';

void main() {
  test('saldo berjalan dihitung mundur dari saldo sekarang', () {
    final rows = withRunningBalance<String>(700, [
      (DateTime(2026, 12, 1), 1000, 'gaji'),
      (DateTime(2026, 12, 3), -300, 'makan'),
    ]);
    expect(rows.first.tx, 'makan');
    expect(rows.first.balanceAfter, 700);
    expect(rows.last.tx, 'gaji');
    expect(rows.last.balanceAfter, 1000);
  });

  test('saldo akhir tiap hari', () {
    final b = dailyBalances(700, [
      (DateTime(2026, 12, 1, 9), 1000),
      (DateTime(2026, 12, 3, 12), -300),
    ], DateTime(2026, 12));
    expect(b.length, 31);
    expect(b[0], 1000);
    expect(b[1], 1000);
    expect(b[2], 700);
    expect(b[30], 700);
  });

  test('saldo harian untuk rentang lintas bulan', () {
    final b = dailyBalancesBetween(
        500,
        [(DateTime(2026, 12, 31, 8), -100)],
        DateTime(2026, 12, 30),
        DateTime(2027, 1, 2));
    expect(b, [600, 500, 500, 500]);
  });
}
