part of 'dashboard_screen.dart';

class _OverviewPage extends StatelessWidget {
  const _OverviewPage({required this.database});
  final AppDatabase database;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
    children: [
      // Ringkas: kartu pemasukan dan pengeluaran harus tetap terlihat di bawahnya.
      _Pop(child: _Block(
        color: AppTheme.coin,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Total saldo', style: TextStyle(fontSize: 13)),
      StreamBuilder<int>(
        stream: database.watchTotalBalance(),
        builder: (context, total) => SizedBox(
          width: double.infinity,
          child: FittedBox(
            alignment: Alignment.centerLeft,
            fit: BoxFit.scaleDown,
            child: _AnimatedMoney(total.data ?? 0, animate: total.hasData, style: const TextStyle(
              fontSize: 33, fontWeight: FontWeight.w800, color: AppTheme.ink)),
          ),
        ),
      ),
          ])),
          const _BlockHero(),
        ]),
      )),
      Row(children: [
        Expanded(child: Text('Rekening', style: Theme.of(context).textTheme.titleMedium)),
        TextButton(
          onPressed: () => _showAllAccounts(context, database),
          child: const Text('Lihat semua'),
        ),
      ]),
      _AccountCards(database: database),
      _ArchivedAccounts(database: database),
      const SizedBox(height: 8),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: _QuickAction(icon: Icons.south_west_rounded, label: 'Masuk', color: const Color(0xFF15803D), onTap: () => _showTransactionDialog(context, database, 'income'))),
        Expanded(child: _QuickAction(icon: Icons.north_east_rounded, label: 'Keluar', color: AppTheme.expense, onTap: () => _showTransactionDialog(context, database, 'expense'))),
        Expanded(child: _QuickAction(icon: Icons.swap_horiz_rounded, label: 'Transfer', color: AppTheme.blue, onTap: () => _showTransferDialog(context, database))),
        Expanded(child: _QuickAction(icon: Icons.bar_chart_rounded, label: 'Laporan', color: AppTheme.xp, onTap: () => _openReports(context, database))),
      ]),
      const SizedBox(height: 8),
      _StatusBars(database: database),
      _MonthSummary(database: database),
      _BackupReminder(database: database),
      const _SideloadReminder(),
    ],
  );
}

/// Ringkasan bulan ini, grafik 7 hari, tagihan, dan transaksi terakhir.
class _MonthSummary extends StatelessWidget {
  const _MonthSummary({required this.database});
  final AppDatabase database;

  @override
  Widget build(BuildContext context) => StreamBuilder<List<Account>>(
    stream: database.watchAccounts(),
    builder: (context, accounts) => StreamBuilder<List<FinanceTransaction>>(
      stream: database.watchTransactions(),
      builder: (context, transactions) => StreamBuilder<List<Bill>>(
        stream: database.watchBills(),
        builder: (context, bills) {
          final active = {for (final a in accounts.data ?? <Account>[]) a.id};
          final list = [
            for (final tx in transactions.data ?? <FinanceTransaction>[])
              if (active.contains(tx.accountId)) tx,
          ]..sort((a, b) => b.occurredAt.compareTo(a.occurredAt));
          final now = DateTime.now();
          var income = 0;
          var expense = 0;
          final days = List<int>.filled(7, 0);
          for (final tx in list) {
            if (tx.occurredAt.year == now.year && tx.occurredAt.month == now.month) {
              if (tx.type == 'income') income += tx.amount;
              if (tx.type == 'expense') expense += tx.amount;
            }
            // UTC agar selisih hari tidak terpengaruh perubahan jam.
            final age = DateTime.utc(now.year, now.month, now.day)
                .difference(DateTime.utc(tx.occurredAt.year, tx.occurredAt.month, tx.occurredAt.day))
                .inDays;
            if (tx.type == 'expense' && age >= 0 && age < 7) {
              days[6 - age] += tx.amount;
            }
          }
          final unpaid = (bills.data ?? <Bill>[]).where((b) => !b.isPaid).toList()
            ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
          return Column(children: [
            _HomeCard(
              key: const Key('balance-card'),
              children: [
                _HomeLine('Masuk bulan ini', _money(income)),
                _HomeLine('Keluar bulan ini', _money(expense)),
                _SafeToSpendLine(database: database),
              ],
            ),
            _HomeCard(title: 'Pengeluaran 7 hari', children: [
              _HomeLine('Total', _money(days.fold<int>(0, (a, b) => a + b))),
              const SizedBox(height: 8),
              SizedBox(
                height: 56,
                width: double.infinity,
                child: CustomPaint(painter: _SparklinePainter(
                    days, Theme.of(context).colorScheme.primary)),
              ),
              const SizedBox(height: 4),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                for (var i = 6; i >= 0; i--)
                  Expanded(child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(DateFormat('E', 'id_ID').format(DateTime(now.year, now.month, now.day - i)),
                        style: Theme.of(context).textTheme.labelSmall),
                  )),
              ]),
            ]),
            if (unpaid.isNotEmpty)
              _HomeCard(title: 'BOSS: tagihan terdekat', children: [
                _HomeLine(
                  '${unpaid.first.title} • ${DateFormat('dd MMM', 'id_ID').format(unpaid.first.dueDate)}',
                  _money(unpaid.first.amount),
                ),
              ]),
            if (list.isNotEmpty)
              _HomeCard(title: 'Transaksi terakhir', children: [
                for (final tx in list.take(3))
                  _HomeLine(
                    tx.title,
                    '${tx.type == 'income' ? '+' : tx.type == 'expense' ? '-' : ''}${_money(tx.amount)}',
                  ),
              ]),
          ]);
        },
      ),
    ),
  );
}

class _HomeCard extends StatelessWidget {
  const _HomeCard({super.key, this.title, required this.children});
  final String? title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 10),
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null)
            Text(title!, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
          ...children,
        ],
      ),
    ),
  );
}

class _HomeLine extends StatelessWidget {
  const _HomeLine(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 7),
    child: Row(children: [
      Expanded(child: Text(label, maxLines: 2, overflow: TextOverflow.ellipsis)),
      const SizedBox(width: 8),
      Text(value, style: const TextStyle(fontWeight: FontWeight.w800)),
    ]),
  );
}

class _SparklinePainter extends CustomPainter {
  const _SparklinePainter(this.values, this.color);
  final List<int> values;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final top = values.fold<int>(1, math.max);
    final step = size.width / (values.length - 1);
    Offset point(int i) => Offset(step * i, size.height - 4 - (size.height - 8) * values[i] / top);
    final path = Path()..moveTo(point(0).dx, point(0).dy);
    for (var i = 1; i < values.length; i++) {
      path.lineTo(point(i).dx, point(i).dy);
    }
    canvas.drawPath(path, Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeJoin = StrokeJoin.round);
  }

  @override
  bool shouldRepaint(_SparklinePainter old) => !listEquals(old.values, values) || old.color != color;
}

/// Warna kartu mengikuti nama bank/dompet agar mudah dikenali.
Color _accountColor(String name) {
  const known = {
    'shopee': Color(0xFFC2410C), 'gopay': Color(0xFF0369A1),
    'dana': Color(0xFF1D4ED8), 'ovo': Color(0xFF6D28D9),
    'linkaja': Color(0xFFB91C1C), 'krom': Color(0xFF7C3AED),
    'bni': Color(0xFFC2410C), 'bjb': Color(0xFF1E40AF),
    'dompet': Color(0xFF047857), 'cash': Color(0xFF047857),
  };
  final key = name.toLowerCase().replaceAll(' ', '');
  for (final entry in known.entries) {
    if (key.contains(entry.key)) return entry.value;
  }
  const others = [Color(0xFF9D174D), Color(0xFF0F766E), Color(0xFF4338CA), Color(0xFF854D0E)];
  return others[key.codeUnits.fold<int>(0, (a, b) => a + b) % others.length];
}

class _AccountCards extends StatelessWidget {
  const _AccountCards({required this.database});
  final AppDatabase database;

  @override
  Widget build(BuildContext context) => StreamBuilder<List<(Account, int)>>(
    stream: database.watchAccountsByBalance(),
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return const Card(child: ListTile(title: Text('Rekening gagal dimuat.')));
      }
      final items = snapshot.data ?? const <(Account, int)>[];
      if (items.isEmpty) {
        return const Card(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Text('Belum ada rekening. Tambahkan rekening pertama.'),
          ),
        );
      }
      return SizedBox(
        // Tinggi mengikuti ukuran teks agar isi kartu tidak terpotong.
        height: 62 + MediaQuery.textScalerOf(context).scale(66),
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: items.length,
          separatorBuilder: (_, __) => const SizedBox(width: 10),
          itemBuilder: (context, index) {
            final (account, balance) = items[index];
            const white = TextStyle(color: Colors.white);
            return SizedBox(
              width: 224,
              child: Material(
                borderRadius: BorderRadius.circular(12),
                elevation: 4,
                clipBehavior: Clip.antiAlias,
                child: Ink(
                  decoration: BoxDecoration(gradient: LinearGradient(
                    begin: Alignment.topLeft, end: Alignment.bottomRight,
                    colors: [_accountColor(account.name), const Color(0xFF111827)],
                  )),
                  child: InkWell(
                    onTap: () => _showAccountDialog(context, database, account: account),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            Expanded(child: Text(account.name, maxLines: 1, overflow: TextOverflow.ellipsis,
                                style: white.copyWith(fontWeight: FontWeight.w700))),
                            const Icon(Icons.contactless_rounded, color: Colors.white70, size: 18),
                          ]),
                          const SizedBox(height: 8),
                          Container(width: 30, height: 21, decoration: BoxDecoration(
                              color: const Color(0xFFFACC15), borderRadius: BorderRadius.circular(5))),
                          const Spacer(),
                          Text(account.type, style: const TextStyle(color: Colors.white70, fontSize: 11)),
                          SizedBox(
                            width: double.infinity,
                            child: FittedBox(
                              alignment: Alignment.centerLeft,
                              fit: BoxFit.scaleDown,
                              child: _AnimatedMoney(balance,
                                  style: white.copyWith(fontSize: 19, fontWeight: FontWeight.w800)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      );
    },
  );
}

Future<void> _showAllAccounts(BuildContext context, AppDatabase db) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: StreamBuilder<List<(Account, int)>>(
          stream: db.watchAccountsByBalance(),
          builder: (_, snapshot) {
            final rows = snapshot.data ?? const <(Account, int)>[];
            final total = rows.fold<int>(0, (sum, row) => sum + row.$2);
            return ListView(
              shrinkWrap: true,
              children: [
                ListTile(
                  title: const Text('Total Saldo',
                      style: TextStyle(fontWeight: FontWeight.w700)),
                  trailing: Text(_money(total),
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                ),
                const Divider(height: 1),
                for (final (account, balance) in rows) ...[
                  ListTile(
                    leading: CircleAvatar(
                      backgroundColor: _accountColor(account.name),
                      child: Text(account.name.characters.first.toUpperCase(),
                          style: const TextStyle(color: Colors.white)),
                    ),
                    title: Text(account.name),
                    subtitle: Text(_money(balance),
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () {
                      Navigator.pop(sheetContext);
                      _showAccountDialog(context, db, account: account);
                    },
                  ),
                  const Divider(height: 1, indent: 72),
                ],
              ],
            );
          },
        ),
      ),
    );

class _FinancialHealthCard extends StatelessWidget {
  const _FinancialHealthCard({required this.database});
  final AppDatabase database;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month);
    final end = DateTime(now.year, now.month + 1);
    return StreamBuilder<List<FinanceTransaction>>(
      stream: database.watchTransactions(),
      builder: (context, txSnapshot) => StreamBuilder<List<Budget>>(
        stream: database.watchBudgetsForMonth(now),
        builder: (context, budgetSnapshot) {
          final transactions = (txSnapshot.data ?? <FinanceTransaction>[]).where((tx) =>
            tx.type != 'transfer' && !tx.occurredAt.isBefore(start) && tx.occurredAt.isBefore(end)
          );
          var income = 0;
          var expense = 0;
          for (final tx in transactions) {
            if (tx.type == 'income') income += tx.amount;
            if (tx.type == 'expense') expense += tx.amount;
          }
          final budgets = budgetSnapshot.data ?? <Budget>[];
          final byCategory = <String, int>{};
          for (final tx in txSnapshot.data ?? <FinanceTransaction>[]) {
            if (tx.type == 'expense' && !tx.occurredAt.isBefore(start) && tx.occurredAt.isBefore(end)) {
              final category = tx.category?.trim().isNotEmpty == true ? tx.category! : 'Tanpa kategori';
              byCategory[category] = (byCategory[category] ?? 0) + tx.amount;
            }
          }
          final hasIncome = income > 0;
          final savingsRate = hasIncome ? (income - expense) / income : 0.0;
          final savingsPoints = !hasIncome ? 0 : savingsRate >= 0.30 ? 70 : savingsRate >= 0.20 ? 60 : savingsRate >= 0.10 ? 45 : savingsRate >= 0 ? 30 : 10;
          final totalBudget = budgets.fold<int>(0, (sum, b) => sum + b.monthlyLimit);
          final overBudget = budgets.any((b) => (byCategory[b.category] ?? 0) > b.monthlyLimit);
          final budgetPoints = budgets.isEmpty ? 0 : overBudget ? 0 : 30;
          final score = savingsPoints + budgetPoints;
          final status = !hasIncome ? 'Belum cukup data pemasukan' : budgets.isEmpty ? 'Lengkapi anggaran untuk skor penuh' : score >= 85 ? 'Kondisi cukup sehat' : score >= 60 ? 'Perlu dijaga' : 'Perlu perbaikan';
          return Card(child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Indikator kesehatan keuangan', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 4),
              Text('Berdasarkan arus kas dan kepatuhan anggaran bulan ini.', style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 12),
              Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                SizedBox(width: 68, height: 68, child: Stack(fit: StackFit.expand, children: [
                  CircularProgressIndicator(value: hasIncome ? score / 100 : 0, strokeWidth: 7),
                  Center(child: Text(hasIncome ? '$score' : '—', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold))),
                ])),
                const SizedBox(width: 14),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(status, style: const TextStyle(fontWeight: FontWeight.w600)),
                  Text('Arus kas bersih: ${_money(income - expense)}'),
                  Text('Tingkat tabungan: ${hasIncome ? (savingsRate * 100).toStringAsFixed(1) : '—'}%', style: Theme.of(context).textTheme.bodySmall),
                ])),
              ]),
              const SizedBox(height: 8),
              _OverviewLine(label: 'Poin arus kas', value: '$savingsPoints / 70'),
              _OverviewLine(label: 'Poin anggaran', value: budgets.isEmpty ? 'Belum dinilai' : '$budgetPoints / 30', color: overBudget ? Colors.red : null),
              if (budgets.isNotEmpty) _OverviewLine(label: 'Total batas anggaran', value: _money(totalBudget)),
              const SizedBox(height: 4),
              Text('Skor ini indikator sederhana, bukan penilaian kredit. Utang, aset, dan dana darurat belum diperhitungkan.', style: Theme.of(context).textTheme.bodySmall),
            ]),
          ));
        },
      ),
    );
  }
}

class _SpendingInsightsCard extends StatelessWidget {
  const _SpendingInsightsCard({required this.database});
  final AppDatabase database;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month);
    final end = DateTime(now.year, now.month + 1);
    return StreamBuilder<List<FinanceTransaction>>(
      stream: database.watchTransactions(),
      builder: (context, snapshot) {
        final totals = <String, int>{};
        var expense = 0;
        var income = 0;
        for (final tx in snapshot.data ?? <FinanceTransaction>[]) {
          if (tx.occurredAt.isBefore(start) || !tx.occurredAt.isBefore(end)) continue;
          if (tx.type == 'income') income += tx.amount;
          if (tx.type == 'expense') {
            expense += tx.amount;
            final category = tx.category?.trim().isNotEmpty == true ? tx.category! : 'Tanpa kategori';
            totals[category] = (totals[category] ?? 0) + tx.amount;
          }
        }
        final sorted = totals.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
        return Card(child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Analisis pengeluaran', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            _OverviewLine(label: 'Total pengeluaran bulan ini', value: _money(expense), strong: true),
            _OverviewLine(label: 'Total pemasukan bulan ini', value: _money(income)),
            _OverviewLine(label: 'Rasio pengeluaran terhadap pemasukan', value: income == 0 ? 'Belum tersedia' : '${(expense * 100 / income).toStringAsFixed(1)}%'),
            const Divider(),
            Text('Kategori pengeluaran terbesar', style: Theme.of(context).textTheme.bodyMedium),
            if (sorted.isEmpty)
              const Padding(padding: EdgeInsets.only(top: 6), child: Text('Belum ada data pengeluaran bulan ini.'))
            else ...sorted.take(3).map((entry) => _OverviewCategoryLine(label: entry.key, amount: entry.value, total: expense)),
          ]),
        ));
      },
    );
  }
}

class _DetailedMonthlyOverview extends StatelessWidget {
  const _DetailedMonthlyOverview({required this.database});
  final AppDatabase database;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month);
    final end = DateTime(now.year, now.month + 1);
    final today = DateTime(now.year, now.month, now.day);
    return StreamBuilder<List<FinanceTransaction>>(
      stream: database.watchTransactions(),
      builder: (context, txSnapshot) {
        final transactions = (txSnapshot.data ?? []).where((tx) =>
          tx.type != 'transfer' && !tx.occurredAt.isBefore(start) && tx.occurredAt.isBefore(end)
        ).toList();
        var income = 0;
        var expense = 0;
        final byCategory = <String, int>{};
        for (final tx in transactions) {
          if (tx.type == 'income') {
            income += tx.amount;
          } else if (tx.type == 'expense') {
            expense += tx.amount;
            final category = tx.category?.trim().isNotEmpty == true ? tx.category! : 'Tanpa kategori';
            byCategory[category] = (byCategory[category] ?? 0) + tx.amount;
          }
        }
        final sortedCategories = byCategory.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Ringkasan keuangan bulanan', style: Theme.of(context).textTheme.titleLarge),
          Text(DateFormat('MMMM yyyy', 'id_ID').format(now), style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: _OverviewMetric(title: 'Pemasukan', value: income, color: Colors.green, hideable: true)),
            const SizedBox(width: 8),
            Expanded(child: _OverviewMetric(title: 'Pengeluaran', value: expense, color: Colors.red, hideable: true)),
          ]),
          const SizedBox(height: 8),
          Card(child: ListTile(
            title: const Text('Arus kas bersih bulan ini'),
            subtitle: const Text('Pemasukan dikurangi pengeluaran'),
            trailing: Text(_money(income - expense), style: TextStyle(fontWeight: FontWeight.bold, color: income >= expense ? Colors.green : Colors.red)),
          )),
          const SizedBox(height: 8),
          StreamBuilder<List<Bill>>(
            stream: database.watchBills(),
            builder: (context, billSnapshot) {
              final bills = billSnapshot.data ?? <Bill>[];
              final unpaid = bills.where((b) => !b.isPaid).toList();
              final dueThisMonth = unpaid.where((b) => !b.dueDate.isBefore(start) && b.dueDate.isBefore(end)).toList();
              final overdue = unpaid.where((b) => DateTime(b.dueDate.year, b.dueDate.month, b.dueDate.day).isBefore(today)).toList();
              final totalUnpaid = unpaid.fold<int>(0, (sum, b) => sum + b.amount);
              final totalMonth = dueThisMonth.fold<int>(0, (sum, b) => sum + b.amount);
              return Card(child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Tagihan yang harus dibayar', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  _OverviewLine(label: 'Total tagihan belum lunas', value: _money(totalUnpaid), strong: true),
                  _OverviewLine(label: 'Tagihan jatuh tempo bulan ini', value: _money(totalMonth)),
                  _OverviewLine(label: 'Jumlah tagihan belum lunas', value: '${unpaid.length} tagihan'),
                  _OverviewLine(label: 'Sudah melewati jatuh tempo', value: '${overdue.length} tagihan', color: overdue.isEmpty ? null : Colors.red),
                ]),
              ));
            },
          ),
          const SizedBox(height: 8),
          StreamBuilder<List<Debt>>(
            stream: database.watchDebts(),
            builder: (context, debtSnapshot) {
              final debts = debtSnapshot.data ?? <Debt>[];
              return FutureBuilder<List<int>>(
                future: Future.wait(debts.map((d) => database.debtRemaining(d.id))),
                builder: (context, remainingSnapshot) {
                  final remaining = remainingSnapshot.data ?? debts.map((d) => d.amount).toList();
                  var payable = 0; var receivable = 0; var payableCount = 0; var receivableCount = 0;
                  for (var i = 0; i < debts.length; i++) {
                    if (debts[i].direction == 'payable') {
                      payable += remaining[i]; if (remaining[i] > 0) payableCount++;
                    } else {
                      receivable += remaining[i]; if (remaining[i] > 0) receivableCount++;
                    }
                  }
                  return Card(child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Utang & piutang tersisa', style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 8),
                      _OverviewLine(label: 'Utang yang masih harus dibayar ($payableCount)', value: _money(payable), color: Colors.red),
                      _OverviewLine(label: 'Piutang yang belum diterima ($receivableCount)', value: _money(receivable), color: Colors.green),
                    ]),
                  ));
                },
              );
            },
          ),
          const SizedBox(height: 8),
          StreamBuilder<List<Budget>>(
            stream: database.watchBudgetsForMonth(now),
            builder: (context, budgetSnapshot) {
              final budgets = budgetSnapshot.data ?? <Budget>[];
              final totalLimit = budgets.fold<int>(0, (sum, b) => sum + b.monthlyLimit);
              final spentForBudget = budgets.fold<int>(0, (sum, b) => sum + (byCategory[b.category] ?? 0));
              return Card(child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Anggaran bulan ini', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  _OverviewLine(label: 'Total batas anggaran', value: _money(totalLimit)),
                  _OverviewLine(label: 'Pengeluaran kategori beranggaran', value: _money(spentForBudget)),
                  _OverviewLine(label: 'Sisa anggaran', value: _money(totalLimit - spentForBudget), color: spentForBudget > totalLimit ? Colors.red : Colors.green),
                  if (budgets.isEmpty) const Text('Belum ada anggaran yang dibuat.', style: TextStyle(fontSize: 12)),
                ]),
              ));
            },
          ),
          const SizedBox(height: 8),
          Card(child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Pengeluaran per kategori', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              if (sortedCategories.isEmpty) const Text('Belum ada pengeluaran bulan ini.')
              else ...sortedCategories.map((entry) => _OverviewCategoryLine(label: entry.key, amount: entry.value, total: expense)),
            ]),
          )),
        ]);
      },
    );
  }
}

class _OverviewCategoryLine extends StatelessWidget {
  const _OverviewCategoryLine({required this.label, required this.amount, required this.total});
  final String label; final int amount; final int total;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(child: Text(label)),
        Text(_money(amount), style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(width: 8),
        Text(total == 0 ? '0%' : '${(amount * 100 / total).round()}%', style: Theme.of(context).textTheme.bodySmall),
      ]),
      const SizedBox(height: 4),
      _AnimatedBar(value: total == 0 ? 0 : (amount / total).clamp(0.0, 1.0)),
    ]),
  );
}

class _WeeklyCashFlowCard extends StatelessWidget {
  const _WeeklyCashFlowCard({required this.database});
  final AppDatabase database;

  @override
  Widget build(BuildContext context) => StreamBuilder<List<FinanceTransaction>>(
    stream: database.watchTransactions(),
    builder: (context, snapshot) {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final days = List.generate(7, (index) => today.subtract(Duration(days: 6 - index)));
      final income = List<int>.filled(7, 0);
      final expense = List<int>.filled(7, 0);

      for (final tx in snapshot.data ?? <FinanceTransaction>[]) {
        final date = DateTime(tx.occurredAt.year, tx.occurredAt.month, tx.occurredAt.day);
        final index = date.difference(days.first).inDays;
        if (index < 0 || index >= 7) continue;
        if (tx.type == 'income') income[index] += tx.amount;
        if (tx.type == 'expense') expense[index] += tx.amount;
      }

      final totalIncome = income.fold<int>(0, (sum, value) => sum + value);
      final totalExpense = expense.fold<int>(0, (sum, value) => sum + value);
      final maxValue = [...income, ...expense].fold<int>(
        0,
        (current, value) => value > current ? value : current,
      );
      final maxBar = maxValue == 0 ? 1 : maxValue.toDouble();
      final colors = Theme.of(context).colorScheme;

      return Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Arus kas 7 hari', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _CashFlowTotal(
                      label: 'Pemasukan',
                      amount: totalIncome,
                      color: Colors.green.shade700,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _CashFlowTotal(
                      label: 'Pengeluaran',
                      amount: totalExpense,
                      color: colors.error,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 104,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: List.generate(7, (index) {
                    final incomeHeight = income[index] / maxBar * 66;
                    final expenseHeight = expense[index] / maxBar * 66;
                    return Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                _CashFlowBar(
                                  height: incomeHeight,
                                  color: Colors.green.shade600,
                                ),
                                const SizedBox(width: 3),
                                _CashFlowBar(
                                  height: expenseHeight,
                                  color: colors.error,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 7),
                          Text(
                            DateFormat('EEEEE', 'id_ID').format(days[index]),
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                        ],
                      ),
                    );
                  }),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _CashFlowLegend(color: Colors.green.shade600, label: 'Masuk'),
                  const SizedBox(width: 18),
                  _CashFlowLegend(color: colors.error, label: 'Keluar'),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _CashFlowTotal extends StatelessWidget {
  const _CashFlowTotal({
    required this.label,
    required this.amount,
    required this.color,
  });

  final String label;
  final int amount;
  final Color color;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: Theme.of(context).textTheme.bodySmall),
      const SizedBox(height: 3),
      Text(
        _money(amount),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
          color: color,
          fontWeight: FontWeight.bold,
        ),
      ),
    ],
  );
}

class _CashFlowBar extends StatelessWidget {
  const _CashFlowBar({required this.height, required this.color});
  final double height;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 9,
    height: height.clamp(2.0, 66.0),
    decoration: BoxDecoration(
      color: color,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
    ),
  );
}

class _CashFlowLegend extends StatelessWidget {
  const _CashFlowLegend({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
      const SizedBox(width: 5),
      Text(label, style: Theme.of(context).textTheme.labelSmall),
    ],
  );
}

class _FinancialForecastCard extends StatefulWidget {
  const _FinancialForecastCard({required this.database});
  final AppDatabase database;
  @override
  State<_FinancialForecastCard> createState() => _FinancialForecastCardState();
}

class _FinancialForecastCardState extends State<_FinancialForecastCard> {
  int _days = 30;

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final start = DateTime(today.year, today.month, today.day);
    final end = start.add(Duration(days: _days));

    return StreamBuilder<int>(
      stream: widget.database.watchTotalBalance(),
      builder: (context, balanceSnapshot) => StreamBuilder<List<Bill>>(
        stream: widget.database.watchBills(),
        builder: (context, billsSnapshot) => StreamBuilder<List<Debt>>(
          stream: widget.database.watchDebts(),
          builder: (context, debtsSnapshot) => StreamBuilder<List<RecurringTransaction>>(
            stream: widget.database.watchRecurringTransactions(),
            builder: (context, recurringSnapshot) {
              final bills = (billsSnapshot.data ?? <Bill>[]).where((bill) =>
                !bill.isPaid && !bill.dueDate.isBefore(start) && bill.dueDate.isBefore(end)
              ).toList();
              final debts = (debtsSnapshot.data ?? <Debt>[]).where((debt) =>
                debt.dueDate != null && !debt.dueDate!.isBefore(start) && debt.dueDate!.isBefore(end)
              ).toList();
              final schedules = (recurringSnapshot.data ?? <RecurringTransaction>[])
                  .where((schedule) => schedule.isActive).toList();

              var recurringIncome = 0;
              var recurringExpense = 0;
              for (final schedule in schedules) {
                var due = schedule.nextDueDate;
                while (due.isBefore(end) &&
                    (schedule.endDate == null || !due.isAfter(schedule.endDate!))) {
                  if (!due.isBefore(start)) {
                    if (schedule.type == 'income') {
                      recurringIncome += schedule.amount;
                    } else if (schedule.type == 'expense') {
                      recurringExpense += schedule.amount;
                    }
                  }
                  final nextMonth = DateTime(due.year, due.month + 1, 1);
                  final lastDay = DateTime(nextMonth.year, nextMonth.month + 1, 0).day;
                  due = DateTime(nextMonth.year, nextMonth.month,
                      schedule.dayOfMonth > lastDay ? lastDay : schedule.dayOfMonth);
                }
              }

              final balance = balanceSnapshot.data ?? 0;
              return FutureBuilder<List<int>>(
                future: Future.wait(debts.map((debt) =>
                    widget.database.debtRemaining(debt.id))),
                builder: (context, remainingSnapshot) {
                  final remaining = remainingSnapshot.data ??
                      debts.map((debt) => debt.amount).toList();
                  var payable = 0;
                  var receivable = 0;
                  for (var i = 0; i < debts.length; i++) {
                    if (debts[i].direction == 'payable') payable += remaining[i];
                    if (debts[i].direction == 'receivable') receivable += remaining[i];
                  }
                  final billTotal = bills.fold<int>(0, (sum, bill) => sum + bill.amount);
                  final out = billTotal + payable + recurringExpense;
                  final projected = balance - out + receivable + recurringIncome;

                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            Expanded(child: Text('Prediksi kondisi keuangan',
                                style: Theme.of(context).textTheme.titleMedium)),
                            SegmentedButton<int>(
                              segments: const [
                                ButtonSegment(value: 30, label: Text('30 hari')),
                                ButtonSegment(value: 90, label: Text('90 hari')),
                              ],
                              selected: {_days},
                              onSelectionChanged: (value) => setState(() => _days = value.first),
                            ),
                          ]),
                          const SizedBox(height: 8),
                          _OverviewLine(label: 'Saldo saat ini', value: _money(balance)),
                          _OverviewLine(label: 'Tagihan & utang', value: '- ${_money(billTotal + payable)}', color: Colors.red),
                          _OverviewLine(label: 'Pengeluaran berulang', value: '- ${_money(recurringExpense)}', color: Colors.red),
                          _OverviewLine(label: 'Piutang jatuh tempo', value: '+ ${_money(receivable)}', color: Colors.green),
                          _OverviewLine(label: 'Pemasukan berulang', value: '+ ${_money(recurringIncome)}', color: Colors.green),
                          const Divider(),
                          _OverviewLine(label: 'Perkiraan saldo akhir', value: _money(projected),
                              color: projected >= 0 ? Colors.green : Colors.red, strong: true),
                          Text(
                            'Prediksi mencakup saldo saat ini, tagihan, utang/piutang jatuh tempo, dan jadwal transaksi berulang. Pemasukan serta pengeluaran tidak terjadwal belum diperhitungkan.',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(10),
              boxShadow: const [BoxShadow(color: Colors.black38, offset: Offset(0, 4))],
            ),
            child: Icon(icon, size: 22, color: Colors.white),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Nominal di Ringkasan, disamarkan saat saldo disembunyikan.
String _money(num value) =>
    AppPreferences.hideBalance.value ? 'Rp ••••••' : _rupiah.format(value);

/// Di iPhone yang dipasang lewat Sideloadly (Apple ID gratis), aplikasi
/// berhenti terbuka setelah 7 hari. Pengingat muncul 2 hari sebelumnya.
class _SideloadReminder extends StatelessWidget {
  const _SideloadReminder();

  @override
  Widget build(BuildContext context) => FutureBuilder<DateTime?>(
    future: installedAt(),
    builder: (context, snapshot) {
      final at = snapshot.data;
      if (at == null) return const SizedBox.shrink();
      final left = sideloadDaysLeft(at, DateTime.now());
      if (left > 2) return const SizedBox.shrink();
      return Card(
        child: ListTile(
          leading: const _MenuIcon(Icons.phonelink_lock_rounded),
          title: Text(left <= 0
              ? 'Masa pasang aplikasi sudah habis'
              : 'Masa pasang tinggal $left hari'),
          subtitle: const Text(
              'Pasang ulang IPA dengan Sideloadly memakai Apple ID yang sama. '
              'Jangan hapus aplikasi agar data tetap ada. Buat backup dulu.'),
        ),
      );
    },
  );
}

class _BackupReminder extends StatelessWidget {
  const _BackupReminder({required this.database});
  final AppDatabase database;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
    valueListenable: AppPreferences.backupDue,
    builder: (context, due, _) => !due
        ? const SizedBox.shrink()
        : Card(
            child: ListTile(
              leading: const _MenuIcon(Icons.backup_rounded),
              title: const Text('Saatnya backup data'),
              subtitle: const Text('Belum ada backup dalam 7 hari terakhir.'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => Scaffold(
                  appBar: AppBar(title: const Text('Backup data')),
                  body: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [Card(child: BackupSection(database: database))],
                  ),
                ),
              )),
            ),
          ),
  );
}

/// Total saldo dikurangi tagihan yang belum lunas sampai akhir bulan.
class _SafeToSpendLine extends StatelessWidget {
  const _SafeToSpendLine({required this.database});
  final AppDatabase database;

  @override
  Widget build(BuildContext context) => StreamBuilder<List<Bill>>(
    stream: database.watchBills(),
    builder: (context, bills) => StreamBuilder<int>(
      stream: database.watchTotalBalance(),
      builder: (context, balance) {
        final items = bills.data ?? const <Bill>[];
        final total = balance.data;
        if (items.isEmpty || total == null) return const SizedBox.shrink();
        final safe = total - unpaidUntilEndOfMonth(items, DateTime.now());
        return _HomeLine(
          safe < 0 ? 'Kurang untuk tagihan bulan ini' : 'Sisa aman dipakai bulan ini',
          _money(safe.abs()),
        );
      },
    ),
  );
}

class _ArchivedAccounts extends StatelessWidget {
  const _ArchivedAccounts({required this.database});
  final AppDatabase database;

  @override
  Widget build(BuildContext context) => StreamBuilder<List<Account>>(
    stream: database.watchArchivedAccounts(),
    builder: (context, snapshot) {
      final items = snapshot.data ?? const <Account>[];
      if (items.isEmpty) return const SizedBox.shrink();
      return ExpansionTile(
        title: Text('Rekening diarsipkan (${items.length})'),
        children: [
          for (final account in items)
            ListTile(
              title: Text(account.name),
              trailing: TextButton(
                onPressed: () => database.setAccountArchived(account.id, false),
                child: const Text('Aktifkan'),
              ),
            ),
        ],
      );
    },
  );
}

/// Bar ala permainan: HP = sisa anggaran bulan ini, XP = tabungan terkumpul.
class _StatusBars extends StatelessWidget {
  const _StatusBars({required this.database});
  final AppDatabase database;

  @override
  Widget build(BuildContext context) => StreamBuilder<List<Budget>>(
    stream: database.watchBudgetsForMonth(DateTime.now()),
    builder: (context, budgets) => StreamBuilder<List<FinanceTransaction>>(
      stream: database.watchTransactions(),
      builder: (context, transactions) => StreamBuilder<List<FinancialGoal>>(
        stream: database.watchFinancialGoals(),
        builder: (context, goals) {
          final now = DateTime.now();
          final limits = budgets.data ?? const <Budget>[];
          final categories = {for (final b in limits) b.category};
          final limit = limits.fold<int>(0, (sum, b) => sum + b.monthlyLimit);
          var spent = 0;
          for (final tx in transactions.data ?? const <FinanceTransaction>[]) {
            if (tx.type == 'expense' &&
                categories.contains(tx.category) &&
                tx.occurredAt.year == now.year &&
                tx.occurredAt.month == now.month) {
              spent += tx.amount;
            }
          }
          var target = 0;
          var saved = 0;
          for (final goal in goals.data ?? const <FinancialGoal>[]) {
            target += goal.targetAmount;
            saved += goal.savedAmount;
          }
          return Column(children: [
            if (limit > 0)
              _GameBar('HP anggaran', (limit - spent) / limit, AppTheme.danger),
            if (target > 0)
              _GameBar('XP tabungan', saved / target, AppTheme.xp),
          ]);
        },
      ),
    ),
  );
}

class _GameBar extends StatelessWidget {
  const _GameBar(this.label, this.ratio, this.color);
  final String label;
  final double ratio;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final value = ratio.clamp(0.0, 1.0);
    return _Block(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: Text(label,
              style: const TextStyle(fontWeight: FontWeight.w800))),
          Text('${(value * 100).round()}%',
              style: const TextStyle(fontWeight: FontWeight.w800)),
        ]),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: SizedBox(
            height: 16,
            child: ColoredBox(
              color: AppTheme.ink,
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: value),
                duration: _blockMotion(context, 900),
                curve: Curves.easeOutBack,
                builder: (context, width, _) => FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: width.clamp(0.0, 1.0),
                  child: ColoredBox(color: color),
                ),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}
