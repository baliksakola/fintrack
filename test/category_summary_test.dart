import 'package:fintrack/core/database/app_database.dart';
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

  test('subcategories are counted under their parent', () {
    FinanceTransaction tx(String id, String category, int amount) =>
        FinanceTransaction(
            id: id,
            type: 'expense',
            accountId: 'a',
            amount: amount,
            title: id,
            category: category,
            occurredAt: DateTime(2026, 12, 5),
            createdAt: DateTime(2026, 12, 5));

    expect(
        expenseByCategory([
          tx('1', 'Makanan', 10),
          tx('2', 'Makanan › Kopi', 5),
        ], DateTime(2026, 12)),
        {'Makanan': 15});
  });
}
