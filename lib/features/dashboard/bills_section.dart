part of 'dashboard_screen.dart';

class BillsSection extends StatefulWidget {
  const BillsSection({super.key, required this.database});

  final AppDatabase database;

  @override
  State<BillsSection> createState() => _BillsSectionState();
}

class _BillsSectionState extends State<BillsSection> {
  bool _byLoan = false;
  bool _remindersEnabled = false;

  @override
  void initState() {
    super.initState();
    _loadReminderState();
  }

  Future<void> _loadReminderState() async {
    try {
      final enabled = await BillNotificationService.instance.hasPermission();
      if (!mounted) return;
      setState(() => _remindersEnabled = enabled);
      if (enabled) await _refreshReminders();
    } catch (_) {
      // Reminder setup should not prevent bill management from working.
    }
  }

  Future<void> _refreshReminders() async {
    final bills = await widget.database.watchBills().first;
    await BillNotificationService.instance.syncBills(bills);
  }

  Future<void> _enableReminders() async {
    try {
      final granted = await BillNotificationService.instance.requestPermission();
      if (!mounted) return;
      if (!granted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text(
            'Izin notifikasi belum diberikan. Aktifkan melalui pengaturan aplikasi Android.',
          )),
        );
        return;
      }
      setState(() => _remindersEnabled = true);
      await _refreshReminders();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(
          'Pengingat tagihan aktif: satu hari sebelum dan pada hari jatuh tempo.',
        )),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal mengaktifkan pengingat: $e')),
        );
      }
    }
  }

  Future<void> _addBill() async {
    final title = TextEditingController();
    final amount = TextEditingController();
    String category = _expenseCategories.first;
    final categories = await _categoriesFor(widget.database, 'expense');
    if (!mounted) return;
    bool monthly = true;
    bool limited = true;
    DateTime dueDate = DateTime.now();
    DateTime repeatUntil = _addMonthsClamped(dueDate, 5);

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Tambah tagihan'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(controller: title, decoration: const InputDecoration(prefixIcon: Icon(Icons.receipt_long_outlined), labelText: 'Nama tagihan')), const SizedBox(height: 12),
              TextField(controller: amount, keyboardType: TextInputType.number, inputFormatters: const [RupiahInputFormatter()],
                decoration: const InputDecoration(prefixIcon: Icon(Icons.payments_outlined), labelText: 'Nominal (Rp)')),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(isExpanded: true, 
                initialValue: category, decoration: const InputDecoration(prefixIcon: Icon(Icons.category_outlined), labelText: 'Kategori'),
                items: categories.map((value) => DropdownMenuItem(value: value, child: Text(value))).toList(),
                onChanged: (value) => setDialogState(() => category = value ?? category),
              ),
              const SizedBox(height: 8),
              ListTile(contentPadding: EdgeInsets.zero, title: const Text('Tanggal mulai'),
                subtitle: Text(DateFormat('dd MMMM yyyy', 'id_ID').format(dueDate)),
                trailing: const Icon(Icons.calendar_month),
                onTap: () async {
                  final picked = await showDatePicker(context: dialogContext, initialDate: dueDate,
                    firstDate: DateTime(2020), lastDate: DateTime(2100));
                  if (picked != null) {
                    setDialogState(() {
                      dueDate = picked;
                      if (repeatUntil.isBefore(dueDate)) {
                        repeatUntil = _addMonthsClamped(dueDate, 5);
                      }
                    });
                  }
                }),
              SwitchListTile(contentPadding: EdgeInsets.zero, value: monthly,
                title: const Text('Ulangi setiap bulan'),
                onChanged: (value) => setDialogState(() => monthly = value)),
              if (monthly) ...[
                CheckboxListTile(contentPadding: EdgeInsets.zero, value: limited,
                  title: const Text('Tentukan batas akhir'), subtitle: const Text('Contoh: 6 atau 12 bulan'),
                  onChanged: (value) => setDialogState(() => limited = value ?? true)),
                if (limited)
                  ListTile(contentPadding: EdgeInsets.zero, title: const Text('Berulang sampai tanggal'),
                    subtitle: Text(DateFormat('dd MMMM yyyy', 'id_ID').format(repeatUntil)),
                    trailing: const Icon(Icons.event),
                    onTap: () async {
                      final picked = await showDatePicker(context: dialogContext,
                        initialDate: repeatUntil.isBefore(dueDate) ? dueDate : repeatUntil,
                        firstDate: dueDate, lastDate: DateTime(2100));
                      if (picked != null) setDialogState(() => repeatUntil = picked);
                    }),
              ],
              if (monthly && limited)
                Align(alignment: Alignment.centerLeft, child: Text(
                  'Jadwal: ${DateFormat('MMM yyyy', 'id_ID').format(dueDate)} – ${DateFormat('MMM yyyy', 'id_ID').format(repeatUntil)}',
                  style: Theme.of(context).textTheme.bodySmall)),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Batal')),
            FilledButton(onPressed: () async {
              final value = int.tryParse(amount.text.replaceAll('.', '').replaceAll(',', '')) ?? 0;
              try {
                await widget.database.addBill(title: title.text, category: category, amount: value,
                  dueDate: dueDate, isMonthly: monthly, repeatUntil: monthly && limited ? repeatUntil : null);
                await _refreshReminders();
                if (dialogContext.mounted) Navigator.pop(dialogContext);
              } catch (e) {
                if (dialogContext.mounted) ScaffoldMessenger.of(dialogContext).showSnackBar(SnackBar(content: Text(e.toString())));
              }
            }, child: const Text('Simpan tagihan')),
          ],
        ),
      ),
    );
    title.dispose();
    amount.dispose();
  }

  Future<void> _editBill(Bill bill) async {
    final title = TextEditingController(text: bill.title);
    final amount = TextEditingController(text: formatThousands(bill.amount));
    String category = bill.category;
    final categories =
        await _categoriesFor(widget.database, 'expense', bill.category);
    if (!mounted) return;
    DateTime dueDate = bill.dueDate;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Edit tagihan'),
          content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: title, decoration: const InputDecoration(prefixIcon: Icon(Icons.receipt_long_outlined), labelText: 'Nama tagihan')), const SizedBox(height: 12),
            TextField(controller: amount, keyboardType: TextInputType.number, inputFormatters: const [RupiahInputFormatter()], decoration: const InputDecoration(prefixIcon: Icon(Icons.payments_outlined), labelText: 'Nominal (Rp)')), const SizedBox(height: 12),
            DropdownButtonFormField<String>(isExpanded: true, 
              initialValue: category,
              decoration: const InputDecoration(prefixIcon: Icon(Icons.category_outlined), labelText: 'Kategori'),
              items: categories.map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
              onChanged: (v) => setDialogState(() => category = v ?? category),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Tanggal jatuh tempo'),
              subtitle: Text(DateFormat('dd MMMM yyyy', 'id_ID').format(dueDate)),
              trailing: const Icon(Icons.calendar_month),
              onTap: () async {
                final picked = await showDatePicker(context: dialogContext, initialDate: dueDate, firstDate: DateTime(2020), lastDate: DateTime(2100));
                if (picked != null) setDialogState(() => dueDate = picked);
              },
            ),
          ])),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Batal')),
            FilledButton(onPressed: () async {
              final value = int.tryParse(amount.text.replaceAll('.', '').replaceAll(',', '')) ?? 0;
              try {
                await widget.database.updateBill(billId: bill.id, title: title.text, category: category, amount: value, dueDate: dueDate);
                await _refreshReminders();
                if (dialogContext.mounted) Navigator.pop(dialogContext);
              } catch (e) {
                if (dialogContext.mounted) ScaffoldMessenger.of(dialogContext).showSnackBar(SnackBar(content: Text(e.toString())));
              }
            }, child: const Text('Simpan perubahan')),
          ],
        ),
      ),
    );
    title.dispose(); amount.dispose();
  }

  Future<void> _deleteBill(Bill bill) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus tagihan?'),
        content: Text('Tagihan "${bill.title}" akan dihapus dari daftar.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Hapus')),
        ],
      ),
    );
    if (ok != true) return;
    await widget.database.deleteBill(bill.id);
    await _refreshReminders();
  }

  Future<void> _payBill(Bill bill) async {
    final accounts = await widget.database.watchAccounts().first;
    if (!mounted) return;
    if (accounts.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tambahkan rekening sebelum membayar tagihan.')),
      );
      return;
    }
    String accountId = accounts.first.id;
    final selected = await showDialog<String>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(scrollable: true, 
          title: const Text('Bayar tagihan'),
          content: DropdownButtonFormField<String>(isExpanded: true, 
            initialValue: accountId,
            decoration: const InputDecoration(prefixIcon: Icon(Icons.account_balance_wallet_outlined), labelText: 'Bayar menggunakan rekening'),
            items: accounts.map((account) => DropdownMenuItem(
              value: account.id,
              child: Text(account.name),
            )).toList(),
            onChanged: (value) => setDialogState(
              () => accountId = value ?? accountId,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, accountId),
              child: const Text('Konfirmasi pembayaran'),
            ),
          ],
        ),
      ),
    );
    if (selected == null) return;
    try {
      await widget.database.markBillPaid(
        billId: bill.id,
        accountId: selected,
      );
      await _refreshReminders();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    }
  }

  List<Widget> _loanCards(List<Bill> items, DateTime today) {
    final loans = summarizeLoans(items);
    if (loans.isEmpty) {
      return const [
        Card(
          child: Padding(
            padding: EdgeInsets.all(12),
            child: Text('Belum ada cicilan. Tagihan bernama sama dengan lebih dari satu jadwal akan muncul di sini.'),
          ),
        ),
      ];
    }
    final date = DateFormat('dd MMM yyyy', 'id_ID');
    final total = loans.fold<int>(0, (sum, loan) => sum + loan.remaining);
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
        child: Row(children: [
          const Expanded(child: Text('Total sisa cicilan')),
          Text(_rupiah.format(total),
              style: const TextStyle(fontWeight: FontWeight.w800)),
        ]),
      ),
      for (final loan in loans)
        Card(
          clipBehavior: Clip.antiAlias,
          child: ExpansionTile(
            key: ValueKey('loan-${loan.title}'),
            shape: const Border(),
            title: Text(loan.title,
                style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Sisa ${_rupiah.format(loan.remaining)}'),
                const SizedBox(height: 6),
                LinearProgressIndicator(
                  value: loan.paidCount / loan.totalCount,
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(4),
                ),
                const SizedBox(height: 6),
                Text('${loan.paidCount} dari ${loan.totalCount} dibayar • lunas ${date.format(loan.lastDue)}'),
                Text('Berikutnya ${date.format(loan.nextDue)} • ${_rupiah.format(loan.unpaid.first.amount)}'),
              ],
            ),
            children: [for (final bill in loan.unpaid) _billRow(bill, today)],
          ),
        ),
    ];
  }

  Widget _billRow(Bill bill, DateTime today) {
    final due = DateTime(bill.dueDate.year, bill.dueDate.month, bill.dueDate.day);
    final days = due.difference(today).inDays;
    final colors = Theme.of(context).colorScheme;
    final color = days < 0
        ? colors.error
        : days <= 3
            ? Colors.orange.shade800
            : colors.onSurfaceVariant;
    final status = days < 0
        ? 'Terlambat ${-days} hari'
        : days == 0
            ? 'Hari ini'
            : '$days hari lagi';
    return ListTile(
      onTap: () => _showBillActions(bill),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12),
      leading: Container(
        width: 44,
        height: 44,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: colors.primary.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(12),
        ),
        child: FittedBox(
          child: Text(
            '${bill.dueDate.day}\n${DateFormat('MMM', 'id_ID').format(bill.dueDate)}',
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ),
      title: Text(bill.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(status, style: TextStyle(color: color)),
      trailing: Text(_rupiah.format(bill.amount),
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
    );
  }

  Future<void> _showBillActions(Bill bill) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(bill.title, style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text('${bill.category} • ${DateFormat('dd MMM yyyy', 'id_ID').format(bill.dueDate)} • ${_rupiah.format(bill.amount)}'),
            ),
            for (final item in const [
              ('pay', Icons.check_circle_outline, 'Bayar'),
              ('edit', Icons.edit_outlined, 'Edit'),
              ('delete', Icons.delete_outline, 'Hapus'),
            ])
              ListTile(
                leading: Icon(item.$2),
                title: Text(item.$3),
                onTap: () => Navigator.pop(sheetContext, item.$1),
              ),
          ],
        ),
      ),
    );
    if (!mounted) return;
    if (action == 'pay') _payBill(bill);
    if (action == 'edit') _editBill(bill);
    if (action == 'delete') _deleteBill(bill);
  }

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text('Tagihan & jatuh tempo',
                style: Theme.of(context).textTheme.titleMedium),
            ),
            IconButton(
              tooltip: _remindersEnabled ? 'Pengingat aktif' : 'Aktifkan pengingat',
              onPressed: _remindersEnabled ? null : _enableReminders,
              icon: Icon(
                _remindersEnabled ? Icons.notifications_active : Icons.notifications_none,
              ),
            ),
            FilledButton.tonalIcon(
              onPressed: _addBill,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Tambah'),
            ),
          ],
        ),
        StreamBuilder<List<Bill>>(
          stream: widget.database.watchBills(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Text('Tagihan tidak dapat dimuat.');
            }
            final items = snapshot.data ?? [];
            if (items.isEmpty) {
              return const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('Belum ada tagihan. Tambahkan listrik, internet, cicilan, atau tagihan rutin lainnya.'),
                ),
              );
            }
            final unpaid = items.where((bill) => !bill.isPaid).toList()
              ..sort((x, y) => x.dueDate.compareTo(y.dueDate));
            final paid = items.where((bill) => bill.isPaid).toList();
            final nextMonth = DateTime(today.year, today.month + 1);
            final dueNow = unpaid.where((bill) => bill.dueDate.isBefore(nextMonth)).toList();
            final months = <DateTime, List<Bill>>{};
            for (final bill in unpaid) {
              months
                  .putIfAbsent(DateTime(bill.dueDate.year, bill.dueDate.month), () => [])
                  .add(bill);
            }
            int total(List<Bill> bills) =>
                bills.fold<int>(0, (sum, bill) => sum + bill.amount);
            final selector = Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: SizedBox(
                width: double.infinity,
                child: SegmentedButton<bool>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: false, label: Text('Per bulan')),
                    ButtonSegment(value: true, label: Text('Per pinjaman')),
                  ],
                  selected: {_byLoan},
                  onSelectionChanged: (value) =>
                      setState(() => _byLoan = value.first),
                ),
              ),
            );
            if (_byLoan) {
              return Column(children: [selector, ..._loanCards(items, todayDate)]);
            }
            return Column(
              children: [
                selector,
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: Container(
                    decoration: const BoxDecoration(gradient: AppTheme.cardGradient),
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Harus dibayar bulan ini',
                            style: TextStyle(color: Color(0xFFC7D2FE), fontSize: 12)),
                        const SizedBox(height: 4),
                        Text(_rupiah.format(total(dueNow)),
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 26,
                                fontWeight: FontWeight.w800)),
                        const SizedBox(height: 4),
                        Text('${dueNow.length} tagihan • ${unpaid.length} belum lunas seluruhnya',
                            style: const TextStyle(color: Color(0xFFC7D2FE), fontSize: 12)),
                      ],
                    ),
                  ),
                ),
                if (unpaid.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(12),
                      child: Text('Tidak ada tagihan yang menunggu pembayaran.'),
                    ),
                  ),
                for (final entry in months.entries)
                  Card(
                    clipBehavior: Clip.antiAlias,
                    child: ExpansionTile(
                      key: ValueKey(entry.key),
                      initiallyExpanded: entry.key == months.keys.first,
                      shape: const Border(),
                      title: Text(DateFormat('MMMM yyyy', 'id_ID').format(entry.key),
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text('${entry.value.length} tagihan • ${_rupiah.format(total(entry.value))}'),
                      children: [
                        for (final bill in entry.value) _billRow(bill, todayDate),
                      ],
                    ),
                  ),
                if (paid.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text('Riwayat tagihan lunas',
                      style: Theme.of(context).textTheme.titleMedium),
                  ),
                  ...paid.take(5).map((bill) => Card(
                    child: ListTile(
                      leading: CircleAvatar(
                        radius: 19,
                        backgroundColor: const Color(0xFF15966F).withValues(alpha: 0.12),
                        child: const Icon(Icons.check_circle_outline,
                          color: Color(0xFF15966F), size: 19),
                      ),
                      title: Text(bill.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(
                        '${DateFormat('dd MMM yyyy', 'id_ID').format(bill.dueDate)} • Lunas ${bill.paidAt == null ? '' : DateFormat('dd MMM yyyy', 'id_ID').format(bill.paidAt!)}',
                      ),
                      trailing: IconButton(
                        tooltip: 'Hapus tagihan',
                        onPressed: () => _deleteBill(bill),
                        icon: const Icon(Icons.delete_outline),
                      ),
                    ),
                  )),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}
