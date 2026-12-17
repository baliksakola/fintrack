import 'package:flutter_test/flutter_test.dart';
import 'package:fintrack/core/finance/category_summary.dart';

void main() {
  test('rankByUsage puts the most used categories first and keeps ties stable', () {
    final ranked = rankByUsage(
        ['Makanan', 'Transportasi', 'Belanja', 'Lainnya'],
        {'Belanja': 5, 'Transportasi': 2});
    expect(ranked, ['Belanja', 'Transportasi', 'Makanan', 'Lainnya']);
  });

  test('sideloadDaysLeft counts down from 7 days', () {
    final installed = DateTime(2026, 12, 12);
    expect(sideloadDaysLeft(installed, DateTime(2026, 12, 12, 9)), 7);
    expect(sideloadDaysLeft(installed, DateTime(2026, 12, 17)), 2);
    expect(sideloadDaysLeft(installed, DateTime(2026, 12, 19)), 0);
  });
}
