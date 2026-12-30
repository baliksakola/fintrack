/// Satu baris mutasi pada sebuah rekening beserta saldo setelahnya.
class AccountMove<T> {
  const AccountMove(this.tx, this.at, this.delta, this.balanceAfter);
  final T tx;
  final DateTime at;
  final int delta;
  final int balanceAfter;
}

/// Mutasi [moves] (tanggal, perubahan, data) diurutkan terbaru dulu; saldo
/// setelah tiap mutasi dihitung mundur dari saldo [current].
List<AccountMove<T>> withRunningBalance<T>(
    int current, List<(DateTime, int, T)> moves) {
  final sorted = [...moves]..sort((a, b) => b.$1.compareTo(a.$1));
  var running = current;
  final out = <AccountMove<T>>[];
  for (final m in sorted) {
    out.add(AccountMove(m.$3, m.$1, m.$2, running));
    running -= m.$2;
  }
  return out;
}

/// Saldo di akhir tiap hari dari [start] sampai [end] (keduanya tanggal).
List<int> dailyBalancesBetween(int current, Iterable<(DateTime, int)> moves,
    DateTime start, DateTime end) {
  final days = DateTime(end.year, end.month, end.day)
          .difference(DateTime(start.year, start.month, start.day))
          .inDays +
      1;
  return [
    for (var i = 0; i < days; i++)
      current -
          moves
              .where((m) => !m.$1.isBefore(
                  DateTime(start.year, start.month, start.day + i + 1)))
              .fold<int>(0, (sum, m) => sum + m.$2),
  ];
}

/// Saldo di akhir tiap hari pada [month]; indeks 0 = tanggal 1.
List<int> dailyBalances(int current, Iterable<(DateTime, int)> moves,
        DateTime month) =>
    dailyBalancesBetween(current, moves, DateTime(month.year, month.month),
        DateTime(month.year, month.month + 1, 0));
