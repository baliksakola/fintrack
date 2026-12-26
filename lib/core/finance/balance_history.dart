/// Saldo di akhir tiap bulan untuk [months] bulan terakhir, dihitung mundur
/// dari [current] memakai perubahan saldo [changes]. Bulan berjalan sama
/// dengan saldo saat ini; saldo awal rekening dianggap sudah ada sejak dulu.
List<(DateTime, int)> balanceHistory(
    int current, Iterable<(DateTime, int)> changes, DateTime now,
    {int months = 6}) {
  return [
    for (var i = months - 1; i >= 0; i--)
      (
        DateTime(now.year, now.month - i),
        i == 0
            ? current
            : current -
                changes
                    .where((c) =>
                        !c.$1.isBefore(DateTime(now.year, now.month - i + 1)))
                    .fold<int>(0, (sum, c) => sum + c.$2),
      )
  ];
}
