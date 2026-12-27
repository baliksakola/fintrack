part of 'dashboard_screen.dart';

class _PlanningPage extends StatefulWidget {
  const _PlanningPage({required this.database});
  final AppDatabase database;

  @override
  State<_PlanningPage> createState() => _PlanningPageState();
}

class _PlanningPageState extends State<_PlanningPage> {
  int _menu = 0;

  static const _menus = [
    (Icons.receipt_long_rounded, 'Tagihan'),
    (Icons.handshake_rounded, 'Utang'),
    (Icons.pie_chart_rounded, 'Anggaran'),
    (Icons.savings_rounded, 'Target'),
    (Icons.autorenew_rounded, 'Berulang'),
  ];

  @override
  Widget build(BuildContext context) {
    final db = widget.database;
    final colors = Theme.of(context).colorScheme;
    final section = switch (_menu) {
      0 => BillsSection(database: db),
      1 => DebtSection(database: db),
      2 => BudgetSection(database: db),
      3 => FinancialGoalsSection(database: db),
      _ => RecurringTransactionsSection(database: db),
    };
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        Text('Kelola rencana keuangan',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800, letterSpacing: -0.3)),
        const SizedBox(height: 3),
        Text('Atur kewajiban, anggaran, dan target.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant)),
        const SizedBox(height: 13),
        Container(
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(17),
            border: Border.all(color: colors.outlineVariant),
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var i = 0; i < _menus.length; i++) ...[
                  if (i > 0) const SizedBox(width: 5),
                  InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => setState(() => _menu = i),
                    child: AnimatedContainer(
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: i == _menu
                            ? colors.primary
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(_menus[i].$1, size: 17,
                              color: i == _menu
                                  ? colors.onPrimary
                                  : colors.onSurfaceVariant),
                          const SizedBox(width: 6),
                          Text(_menus[i].$2,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: i == _menu
                                    ? FontWeight.w700
                                    : FontWeight.w600,
                                color: i == _menu
                                    ? colors.onPrimary
                                    : colors.onSurfaceVariant,
                              )),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        AnimatedSwitcher(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 220),
          transitionBuilder: (child, animation) =>
              FadeTransition(opacity: animation, child: child),
          child: KeyedSubtree(key: ValueKey(_menu), child: section),
        ),
      ],
    );
  }
}

class RecurringTransactionsSection extends StatelessWidget {
  const RecurringTransactionsSection({super.key, required this.database});
  final AppDatabase database;

  Future<void> _edit(BuildContext context, {RecurringTransaction? item}) async {
    final accounts = await database.watchAccounts().first;
    if (!context.mounted) return;
    if (accounts.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tambahkan rekening terlebih dahulu.')),
      );
      return;
    }

    final title = TextEditingController(text: item?.title ?? '');
    final amount = TextEditingController(text: item == null ? '' : formatThousands(item.amount));
    var type = item?.type ?? 'expense';
    var accountId = accounts.any((account) => account.id == item?.accountId)
        ? item!.accountId
        : accounts.first.id;
    var category = item?.category ??
        (type == 'income' ? _incomeCategories.first : _expenseCategories.first);
    final incomeList = await _categoriesFor(database, 'income',
        item?.type == 'income' ? item?.category : null);
    final expenseList = await _categoriesFor(database, 'expense',
        item?.type == 'expense' ? item?.category : null);
    if (!context.mounted) return;
    var firstDate = item?.nextDueDate ?? DateTime.now();
    DateTime? endDate = item?.endDate;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(item == null ? 'Tambah transaksi berulang' : 'Edit transaksi berulang'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'expense', label: Text('Pengeluaran'),
                      icon: Icon(Icons.remove_circle_outline)),
                  ButtonSegment(value: 'income', label: Text('Pemasukan'),
                      icon: Icon(Icons.add_circle_outline)),
                ],
                selected: {type},
                onSelectionChanged: (value) => setState(() {
                  type = value.first;
                  category = type == 'income'
                      ? _incomeCategories.first
                      : _expenseCategories.first;
                }),
              ),
              const SizedBox(height: 12),
              TextField(controller: title,
                  decoration: const InputDecoration(prefixIcon: Icon(Icons.edit_note_rounded), labelText: 'Keterangan')), const SizedBox(height: 12),
              TextField(controller: amount, keyboardType: TextInputType.number, inputFormatters: const [RupiahInputFormatter()],
                  decoration: const InputDecoration(prefixIcon: Icon(Icons.payments_outlined), labelText: 'Nominal (Rp)')),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(isExpanded: true, 
                initialValue: accountId,
                items: accounts.map((account) => DropdownMenuItem(
                    value: account.id, child: Text(account.name))).toList(),
                onChanged: (value) => setState(() => accountId = value ?? accountId),
                decoration: const InputDecoration(prefixIcon: Icon(Icons.account_balance_wallet_outlined), labelText: 'Rekening'),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(isExpanded: true, 
                initialValue: (type == 'income' ? incomeList : expenseList)
                        .contains(category)
                    ? category
                    : (type == 'income' ? _incomeCategories.first : _expenseCategories.first),
                items: (type == 'income' ? incomeList : expenseList)
                    .map((value) => DropdownMenuItem(value: value, child: Text(value)))
                    .toList(),
                onChanged: (value) => setState(() => category = value ?? category),
                decoration: const InputDecoration(prefixIcon: Icon(Icons.category_outlined), labelText: 'Kategori'),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(item == null ? 'Mulai pada' : 'Jadwal berikutnya'),
                subtitle: Text(DateFormat('dd MMMM yyyy', 'id_ID').format(firstDate)),
                trailing: const Icon(Icons.calendar_today),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: firstDate,
                    firstDate: DateTime(2000),
                    lastDate: DateTime(2100),
                  );
                  if (picked != null) setState(() => firstDate = picked);
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Batas akhir (opsional)'),
                subtitle: Text(endDate == null
                    ? 'Tanpa batas akhir'
                    : DateFormat('dd MMMM yyyy', 'id_ID').format(endDate!)),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  if (endDate != null)
                    IconButton(
                      tooltip: 'Hapus batas akhir',
                      onPressed: () => setState(() => endDate = null),
                      icon: const Icon(Icons.clear),
                    ),
                  const Icon(Icons.event),
                ]),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: endDate ?? firstDate,
                    firstDate: firstDate,
                    lastDate: DateTime(2100),
                  );
                  if (picked != null) setState(() => endDate = picked);
                },
              ),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text('Jadwal diulang setiap bulan. Tanggal yang tidak tersedia pada bulan tertentu akan disesuaikan ke hari terakhir bulan tersebut.'),
              ),
            ]),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () async {
                final value = int.tryParse(
                    amount.text.replaceAll('.', '').replaceAll(',', '')) ?? 0;
                try {
                  if (item == null) {
                    await database.addRecurringTransaction(
                      type: type,
                      accountId: accountId,
                      amount: value,
                      title: title.text,
                      category: category,
                      firstDueDate: firstDate,
                      endDate: endDate,
                    );
                  } else {
                    await database.updateRecurringTransaction(
                      id: item.id,
                      type: type,
                      accountId: accountId,
                      amount: value,
                      title: title.text,
                      category: category,
                      nextDueDate: firstDate,
                      endDate: endDate,
                    );
                  }
                  if (dialogContext.mounted) Navigator.pop(dialogContext);
                } catch (error) {
                  if (dialogContext.mounted) {
                    ScaffoldMessenger.of(dialogContext).showSnackBar(
                      SnackBar(content: Text(error.toString())),
                    );
                  }
                }
              },
              child: const Text('Simpan jadwal'),
            ),
          ],
        ),
      ),
    );
    title.dispose();
    amount.dispose();
  }

  Future<void> _process(BuildContext context) async {
    try {
      final count = await database.processDueRecurringTransactions();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(count == 0
            ? 'Tidak ada jadwal yang jatuh tempo.'
            : '$count transaksi berhasil dibuat.'),
      ));
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.toString())),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(children: [
        Expanded(child: Text('Transaksi berulang',
            style: Theme.of(context).textTheme.titleMedium)),
        IconButton(
          onPressed: () => _edit(context),
          icon: const Icon(Icons.add_circle_outline),
          tooltip: 'Tambah jadwal',
        ),
      ]),
      Card(child: Column(children: [
        ListTile(
          leading: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: const Color(0xFF3978D5).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(Icons.autorenew, color: Color(0xFF3978D5)),
          ),
          title: const Text('Proses jadwal jatuh tempo'),
          subtitle: const Text('Membuat transaksi bulanan yang belum dicatat ke saldo.'),
          trailing: const Icon(Icons.play_arrow),
          onTap: () => _process(context),
        ),
        const Divider(height: 1),
        StreamBuilder<List<RecurringTransaction>>(
          stream: database.watchRecurringTransactions(),
          builder: (context, snapshot) {
            final items = snapshot.data ?? <RecurringTransaction>[];
            if (items.isEmpty) {
              return const ListTile(title: Text('Belum ada jadwal transaksi.'));
            }
            return Column(children: items.map((item) {
              final accent = item.type == 'income'
                  ? const Color(0xFF15966F)
                  : const Color(0xFFE05B62);
              return ListTile(
              leading: CircleAvatar(
                radius: 19,
                backgroundColor: accent.withValues(alpha: 0.12),
                child: Icon(
                  item.type == 'income'
                      ? Icons.south_west_rounded
                      : Icons.north_east_rounded,
                  color: accent,
                  size: 19,
                ),
              ),
              title: Text(item.title, style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text(
                '${item.type == 'income' ? 'Pemasukan' : 'Pengeluaran'} • '
                '${_rupiah.format(item.amount)} • Berikutnya: '
                '${DateFormat('dd MMM yyyy', 'id_ID').format(item.nextDueDate)}'
                '${item.endDate == null ? '' : ' • Sampai: ${DateFormat('dd MMM yyyy', 'id_ID').format(item.endDate!)}'}'
                '${item.isActive ? '' : ' • Nonaktif'}',
              ),
              trailing: PopupMenuButton<String>(
                onSelected: (action) async {
                  try {
                    if (action == 'edit') {
                      await _edit(context, item: item);
                    } else if (action == 'toggle') {
                      await database.setRecurringTransactionActive(
                          item.id, !item.isActive);
                    } else if (action == 'delete') {
                      await database.deleteRecurringTransaction(item.id);
                    }
                  } catch (error) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(error.toString())),
                      );
                    }
                  }
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(value: 'edit', child: Text('Edit jadwal')),
                  PopupMenuItem(
                    value: 'toggle',
                    child: Text(item.isActive ? 'Nonaktifkan' : 'Aktifkan'),
                  ),
                  const PopupMenuItem(value: 'delete', child: Text('Hapus jadwal')),
                ],
              ),
            );
            }).toList());
          },
        ),
      ])),
    ],
  );
}
