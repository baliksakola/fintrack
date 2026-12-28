import 'package:fintrack/core/database/app_database.dart';
import 'package:fintrack/core/finance/bill_summary.dart';
import 'package:flutter_test/flutter_test.dart';

Bill _bill(
  String title,
  DateTime due, {
  int amount = 100,
  bool paid = false,
  bool monthly = true,
  bool ends = true,
}) =>
    Bill(
      id: '$title-$due',
      title: title,
      category: 'Tagihan',
      amount: amount,
      dueDate: due,
      isPaid: paid,
      isMonthly: monthly,
      recurrenceEndDate: ends ? DateTime(2027, 6) : null,
      createdAt: DateTime(2026),
    );

void main() {
  final now = DateTime(2026, 12, 4);

  test('counts overdue and this month, not next month or paid bills', () {
    final bills = [
      _bill('a', DateTime(2026, 11, 20), amount: 1),
      _bill('b', DateTime(2026, 12, 31, 23, 59), amount: 10),
      _bill('c', DateTime(2027, 1, 1), amount: 100),
      _bill('d', DateTime(2026, 12, 10), amount: 1000, paid: true),
    ];
    expect(unpaidUntilEndOfMonth(bills, now), 11);
  });

  test('shortfall covers overdue and the next seven days only', () {
    final bills = [
      _bill('telat', DateTime(2026, 11, 30), amount: 100),
      _bill('dekat', DateTime(2026, 12, 11), amount: 200),
      _bill('jauh', DateTime(2026, 12, 12), amount: 5000),
      _bill('lunas', DateTime(2026, 12, 5), amount: 900, paid: true),
    ];
    expect(billShortfall(bills, 250, now), 50);
    expect(billShortfall(bills, 300, now), 0);
    expect(billShortfall(const <Bill>[], -10, now), 0);
  });

  test('groups installments by name and keeps different names apart', () {
    final loans = summarizeLoans([
      _bill('Spinjam 1', DateTime(2026, 11), paid: true),
      _bill('spinjam 1 ', DateTime(2027, 1), amount: 200),
      _bill('Spinjam 1', DateTime(2027, 2), amount: 300),
      _bill('Spinjam 1 Klnx', DateTime(2027, 1, 1)),
      _bill('Spinjam 1 Klnx', DateTime(2027, 2, 1)),
    ]);
    expect(loans.length, 2);
    final first = loans.firstWhere((loan) => loan.totalCount == 3);
    expect(first.paidCount, 1);
    expect(first.remaining, 500);
    expect(first.nextDue, DateTime(2027, 1));
    expect(first.lastDue, DateTime(2027, 2));
  });

  test('skips single, open-ended and fully paid bills', () {
    expect(
      summarizeLoans([
        _bill('Sekali', DateTime(2027, 1)),
        _bill('Listrik', DateTime(2027, 1), ends: false),
        _bill('Listrik', DateTime(2027, 2), ends: false),
        _bill('Lunas', DateTime(2027, 1), paid: true),
        _bill('Lunas', DateTime(2027, 2), paid: true),
      ]),
      isEmpty,
    );
  });
}
