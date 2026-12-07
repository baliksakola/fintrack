part of 'dashboard_screen.dart';

class _BalanceMetric extends StatelessWidget {
  const _BalanceMetric({
    required this.label, required this.amount,
    required this.icon, required this.color,
  });
  final String label;
  final int amount;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 5),
        Expanded(child: Text(label, maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: Colors.white70,
            fontSize: 11, fontWeight: FontWeight.w500))),
      ]),
      const SizedBox(height: 5),
      FittedBox(
        alignment: Alignment.centerLeft,
        fit: BoxFit.scaleDown,
        child: Text(_money(amount), style: TextStyle(
          color: color, fontSize: 16, fontWeight: FontWeight.w800,
        )),
      ),
    ],
  );
}

class _OverviewPage extends StatelessWidget {
  const _OverviewPage({required this.database});
  final AppDatabase database;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
    children: [
      StreamBuilder<int>(
        stream: database.watchTotalBalance(),
        builder: (context, balanceSnapshot) {
          final total = balanceSnapshot.data ?? 0;
          return StreamBuilder<List<Account>>(
            stream: database.watchAccounts(),
            builder: (context, accountSnapshot) {
              final activeAccountIds = (accountSnapshot.data ?? <Account>[])
                  .map((account) => account.id)
                  .toSet();
              return StreamBuilder<List<FinanceTransaction>>(
                stream: database.watchTransactions(),
                builder: (context, transactionSnapshot) {
                  final now = DateTime.now();
                  final monthStart = DateTime(now.year, now.month);
                  final nextMonth = DateTime(now.year, now.month + 1);
                  var income = 0;
                  var expense = 0;
                  for (final tx in transactionSnapshot.data ?? <FinanceTransaction>[]) {
                    if (!activeAccountIds.contains(tx.accountId) ||
                        tx.occurredAt.isBefore(monthStart) ||
                        !tx.occurredAt.isBefore(nextMonth)) {
                      continue;
                    }
                    if (tx.type == 'income') {
                      income += tx.amount;
                    }
                    if (tx.type == 'expense') {
                      expense += tx.amount;
                    }
                  }
                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      const Positioned(
                        left: -16, right: -16, top: 0, height: 72,
                        child: ColoredBox(color: AppTheme.navy),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Card(
                key: const Key('balance-card'),
                clipBehavior: Clip.antiAlias,
                margin: EdgeInsets.zero,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      decoration: const BoxDecoration(gradient: AppTheme.heroGradient),
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Row(children: [
                        Expanded(
                          child: Text('Total saldo', style: TextStyle(
                            color: Colors.white, fontSize: 14,
                            fontWeight: FontWeight.w600,
                          )),
                        ),
                        Icon(Icons.account_balance_wallet_rounded,
                          color: Colors.white, size: 23),
                      ]),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: FittedBox(
                          alignment: Alignment.centerLeft,
                          fit: BoxFit.scaleDown,
                          child: Text(_money(total), style: TextStyle(
                            color: Colors.white, fontSize: 31,
                            fontWeight: FontWeight.w800, letterSpacing: -0.7,
                          )),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text('Gabungan seluruh rekening aktif', style: TextStyle(
                        color: Colors.white, fontSize: 11,
                      )),
                      const SizedBox(height: 18),
                      const Divider(color: Colors.white38),
                      const SizedBox(height: 13),
                      Row(children: [
                        Expanded(child: _BalanceMetric(
                          label: 'Pemasukan bulan ini', amount: income,
                          icon: Icons.south_west_rounded,
                          color: Colors.white,
                        )),
                        Container(width: 1, height: 42,
                          color: Colors.white54),
                        const SizedBox(width: 14),
                        Expanded(child: _BalanceMetric(
                          label: 'Pengeluaran bulan ini', amount: expense,
                          icon: Icons.north_east_rounded,
                          color: Colors.white,
                        )),
                      ]),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text('Menu cepat', style: Theme.of(context).textTheme.labelLarge),
                      const SizedBox(height: 8),
                      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Expanded(child: _QuickAction(icon: Icons.south_west_rounded, label: 'Masuk', onTap: () => _showTransactionDialog(context, database, 'income'))),
                        Expanded(child: _QuickAction(icon: Icons.north_east_rounded, label: 'Keluar', onTap: () => _showTransactionDialog(context, database, 'expense'))),
                        Expanded(child: _QuickAction(icon: Icons.swap_horiz_rounded, label: 'Transfer', onTap: () => _showTransferDialog(context, database))),
                        Expanded(child: _QuickAction(icon: Icons.bar_chart_rounded, label: 'Laporan', onTap: () => _openReports(context, database))),
                      ]),
                        ],
                      ),
                    ),
                  ],
                ),
                        ),
                      ),
                    ],
                  );
                },
              );
            },
          );
        },
      ),
      _SafeToSpendCard(database: database),
      const SizedBox(height: 16),
      Row(
        children: [
          Expanded(
            child: Text('Rekening', style: Theme.of(context).textTheme.titleMedium),
          ),
          TextButton.icon(
            onPressed: () => _showAccountDialog(context, database),
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Tambah'),
          ),
        ],
      ),
      _AccountsList(database: database),
      _ArchivedAccounts(database: database),
      const SizedBox(height: 16),
      _BackupReminder(database: database),
      _WeeklyCashFlowCard(database: database),
      const SizedBox(height: 12),
      _FinancialForecastCard(database: database),
      const SizedBox(height: 12),
      _FinancialHealthCard(database: database),
      const SizedBox(height: 12),
      _SpendingInsightsCard(database: database),
      const SizedBox(height: 12),
      _DetailedMonthlyOverview(database: database),
      const SizedBox(height: 12),
      Text('Transaksi terbaru', style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 8),
      _RecentTransactions(database: database),
    ],
  );
}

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
      LinearProgressIndicator(value: total == 0 ? 0 : (amount / total).clamp(0.0, 1.0)),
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
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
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
              color: primary.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, size: 22, color: primary),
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

class _AccountsList extends StatelessWidget {
  const _AccountsList({required this.database});
  final AppDatabase database;

  @override
  Widget build(BuildContext context) => StreamBuilder<List<Account>>(
    stream: database.watchAccounts(),
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return const Card(child: ListTile(title: Text('Rekening gagal dimuat.')));
      }
      final accounts = snapshot.data ?? [];
      if (accounts.isEmpty) {
        return const Card(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Text('Belum ada rekening. Tambahkan rekening pertama.'),
          ),
        );
      }
      return LayoutBuilder(
        builder: (context, constraints) {
          final columns = constraints.maxWidth >= 520 ? 3 : 2;
          return GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: accounts.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              // Tinggi tetap mengikuti ukuran teks agar isi kartu tidak terpotong.
              mainAxisExtent: 44 + MediaQuery.textScalerOf(context).scale(68),
            ),
            itemBuilder: (context, index) {
              final account = accounts[index];
              final accountColor = account.type == 'Tunai'
                  ? const Color(0xFF15966F)
                  : account.type == 'E-Wallet'
                      ? const Color(0xFF8B5CC7)
                      : const Color(0xFF3978D5);
              final accountIcon = account.type == 'Tunai'
                  ? Icons.payments_outlined
                  : account.type == 'E-Wallet'
                      ? Icons.account_balance_wallet_outlined
                      : Icons.account_balance_outlined;
              return Card(
                margin: EdgeInsets.zero,
                clipBehavior: Clip.antiAlias,
                child: Ink(
                 decoration: BoxDecoration(gradient: LinearGradient(
                   begin: Alignment.topLeft, end: Alignment.bottomRight,
                   colors: [accountColor.withValues(alpha: 0.18), accountColor.withValues(alpha: 0)],
                 )),
                 child: InkWell(
                  onTap: () => _showAccountDialog(context, database, account: account),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: accountColor.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(11),
                              ),
                              child: Icon(accountIcon, size: 19, color: accountColor),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                account.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Icon(Icons.edit_outlined, size: 14,
                              color: Theme.of(context).colorScheme.onSurfaceVariant),
                          ],
                        ),
                      StreamBuilder<int>(
                        stream: database.watchAccountBalance(account.id),
                        builder: (context, balance) => Text(
                          _money(balance.data ?? account.openingBalance),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                        Row(
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: BoxDecoration(
                                color: accountColor,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              account.type,
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: Theme.of(context).colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                 ),
                ),
              );
            },
          );
        },
      );
    },
  );
}

class _RecentTransactions extends StatelessWidget {
  const _RecentTransactions({required this.database});
  final AppDatabase database;

  @override
  Widget build(BuildContext context) => StreamBuilder<List<FinanceTransaction>>(
    stream: database.watchTransactions(),
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return const Card(child: ListTile(title: Text('Transaksi gagal dimuat.')));
      }
      final items = (snapshot.data ?? []).take(5).toList();
      if (items.isEmpty) {
        return const Card(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Text('Belum ada transaksi.'),
          ),
        );
      }
      return Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            for (var index = 0; index < items.length; index++) ...[
              if (index > 0)
                Divider(
                  height: 1,
                  indent: 64,
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
              Builder(
                builder: (context) {
                  final tx = items[index];
                  final isIncome = tx.type == 'income';
                  final isTransfer = tx.type == 'transfer';
                  final amountColor = isIncome
                      ? Colors.green.shade700
                      : isTransfer
                          ? Theme.of(context).colorScheme.onSurface
                          : Theme.of(context).colorScheme.error;
                  return ListTile(
                    dense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
                    leading: CircleAvatar(
                      radius: 19,
                      backgroundColor: amountColor.withValues(alpha: 0.12),
                      child: Icon(
                        isTransfer
                            ? Icons.swap_horiz_rounded
                            : isIncome ? Icons.south_west_rounded : Icons.north_east_rounded,
                        size: 18,
                        color: amountColor,
                      ),
                    ),
                    title: Text(
                      tx.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      DateFormat('dd MMM yyyy', 'id_ID').format(tx.occurredAt),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    trailing: Text(
                      '${isIncome ? '+' : isTransfer ? '' : '-'}${_money(tx.amount)}',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: amountColor,
                        fontSize: 12,
                      ),
                    ),
                  );
                },
              ),
            ],
          ],
        ),
      );
    },
  );
}

/// Nominal di Ringkasan, disamarkan saat saldo disembunyikan.
String _money(num value) =>
    AppPreferences.hideBalance.value ? 'Rp ••••••' : _rupiah.format(value);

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
class _SafeToSpendCard extends StatelessWidget {
  const _SafeToSpendCard({required this.database});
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
        final now = DateTime.now();
        final due = unpaidUntilEndOfMonth(items, now);
        final safe = total - due;
        final lastDay = DateTime(now.year, now.month + 1, 0);
        const muted = TextStyle(color: Color(0xFFDDD6FE), fontSize: 12);
        Widget line(String label, String value) => Row(children: [
          Expanded(child: Text(label, style: muted)),
          Text(value, style: muted),
        ]);
        return Card(
          margin: const EdgeInsets.only(top: 8),
          color: AppTheme.navy,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(safe < 0 ? 'Kurang untuk tagihan bulan ini' : 'Sisa aman dipakai bulan ini',
                    style: muted),
                const SizedBox(height: 4),
                Text(_money(safe.abs()),
                    style: TextStyle(
                        color: safe < 0 ? const Color(0xFFFF9DA2) : Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                line('Total saldo', _money(total)),
                line('Tagihan s.d. ${DateFormat('dd MMM', 'id_ID').format(lastDay)}',
                    '- ${_money(due)}'),
              ],
            ),
          ),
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
