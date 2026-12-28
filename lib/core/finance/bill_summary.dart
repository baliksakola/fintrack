import '../database/app_database.dart';

/// Tagihan belum lunas yang jatuh tempo sampai akhir bulan [now],
/// termasuk yang sudah terlambat.
int unpaidUntilEndOfMonth(Iterable<Bill> bills, DateTime now) {
  final nextMonth = DateTime(now.year, now.month + 1);
  return bills
      .where((bill) => !bill.isPaid && bill.dueDate.isBefore(nextMonth))
      .fold<int>(0, (sum, bill) => sum + bill.amount);
}

/// Kekurangan uang untuk tagihan belum lunas yang jatuh tempo dalam [days]
/// hari sejak [now], termasuk yang terlambat. 0 jika saldo cukup.
int billShortfall(Iterable<Bill> bills, int balance, DateTime now,
    {int days = 7}) {
  final end = DateTime(now.year, now.month, now.day + days + 1);
  final due = bills
      .where((bill) => !bill.isPaid && bill.dueDate.isBefore(end))
      .fold<int>(0, (sum, bill) => sum + bill.amount);
  return due > 0 && due > balance ? due - balance : 0;
}

class LoanSummary {
  const LoanSummary({
    required this.title,
    required this.paidCount,
    required this.unpaid,
    required this.totalCount,
  });

  final String title;
  final int paidCount;
  final int totalCount;

  /// Cicilan belum lunas, urut dari jatuh tempo terdekat.
  final List<Bill> unpaid;

  int get remaining => unpaid.fold<int>(0, (sum, bill) => sum + bill.amount);
  DateTime get nextDue => unpaid.first.dueDate;
  DateTime get lastDue => unpaid.last.dueDate;
}

/// Tagihan bernama sama (abaikan huruf besar/kecil dan spasi tepi) dianggap
/// satu pinjaman. Hanya yang punya lebih dari satu cicilan dan jadwalnya
/// berujung; tagihan bulanan tanpa batas akhir bukan pinjaman.
List<LoanSummary> summarizeLoans(Iterable<Bill> bills) {
  final groups = <String, List<Bill>>{};
  for (final bill in bills) {
    groups.putIfAbsent(bill.title.trim().toLowerCase(), () => []).add(bill);
  }
  final loans = <LoanSummary>[];
  for (final group in groups.values) {
    final openEnded = group.any(
        (bill) => bill.isMonthly && bill.recurrenceEndDate == null);
    final unpaid = group.where((bill) => !bill.isPaid).toList()
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
    if (group.length < 2 || openEnded || unpaid.isEmpty) continue;
    loans.add(LoanSummary(
      title: unpaid.first.title.trim(),
      paidCount: group.length - unpaid.length,
      totalCount: group.length,
      unpaid: unpaid,
    ));
  }
  loans.sort((a, b) => a.nextDue.compareTo(b.nextDue));
  return loans;
}
