import '../database/app_database.dart';

/// Pemisah induk dan anak pada nama subkategori, mis. "Makanan › Kopi".
const subcategorySeparator = ' › ';

/// Kategori induk; kategori tanpa induk dikembalikan apa adanya.
String parentCategory(String name) =>
    name.split(subcategorySeparator).first;

/// Total pengeluaran per kategori pada bulan [month] (transfer tidak dihitung).
Map<String, int> expenseByCategory(
    Iterable<FinanceTransaction> items, DateTime month) {
  final start = DateTime(month.year, month.month);
  final end = DateTime(month.year, month.month + 1);
  final totals = <String, int>{};
  for (final tx in items) {
    if (tx.type != 'expense') continue;
    if (tx.occurredAt.isBefore(start) || !tx.occurredAt.isBefore(end)) continue;
    final name = tx.category?.trim().isNotEmpty == true
        ? parentCategory(tx.category!.trim())
        : 'Tanpa kategori';
    totals[name] = (totals[name] ?? 0) + tx.amount;
  }
  return totals;
}

/// Urutkan [categories] dari yang paling sering dipakai; yang sama sering
/// tetap pada urutan semula.
List<String> rankByUsage(List<String> categories, Map<String, int> counts) {
  final indexed = [for (var i = 0; i < categories.length; i++) (i, categories[i])];
  indexed.sort((a, b) {
    final byCount = (counts[b.$2] ?? 0).compareTo(counts[a.$2] ?? 0);
    return byCount != 0 ? byCount : a.$1.compareTo(b.$1);
  });
  return [for (final e in indexed) e.$2];
}

/// Masa pasang aplikasi iPhone yang dipasang dengan Apple ID gratis: 7 hari.
int sideloadDaysLeft(DateTime installedAt, DateTime now) =>
    7 - now.difference(installedAt).inDays;

/// Perubahan dibanding bulan lalu, misalnya "Naik 20% dari bulan lalu".
String changeLabel(int now, int before) {
  if (before <= 0) return 'Belum ada di bulan lalu';
  final percent = ((now - before).abs() * 100 / before).round();
  if (percent == 0) return 'Sama seperti bulan lalu';
  return '${now > before ? 'Naik' : 'Turun'} $percent% dari bulan lalu';
}
