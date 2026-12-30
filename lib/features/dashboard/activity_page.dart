part of 'dashboard_screen.dart';

class _ActivityPage extends StatelessWidget {
  const _ActivityPage({required this.database});
  final AppDatabase database;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
    children: [
      TransactionHistorySection(database: database),
    ],
  );
}

class TransactionHistorySection extends StatefulWidget {
  const TransactionHistorySection({super.key, required this.database});

  final AppDatabase database;

  @override
  State<TransactionHistorySection> createState() => _TransactionHistorySectionState();
}

class _TransactionHistorySectionState extends State<TransactionHistorySection> {
  final _searchController = TextEditingController();
  String _typeFilter = 'Semua';
  // Periode yang ditampilkan: Hari, Bulan, Semua, atau Rentang (custom).
  String _mode = 'Bulan';
  DateTime _anchor = DateTime.now();
  DateTimeRange? _dateRange;

  DateTimeRange? get _activeRange {
    final day = DateTime(_anchor.year, _anchor.month, _anchor.day);
    switch (_mode) {
      case 'Hari':
        return DateTimeRange(start: day, end: day);
      case 'Bulan':
        return DateTimeRange(
          start: DateTime(_anchor.year, _anchor.month),
          end: DateTime(_anchor.year, _anchor.month + 1, 0),
        );
      case 'Rentang':
        return _dateRange;
      default:
        return null;
    }
  }

  void _shift(int step) => setState(() {
        _anchor = _mode == 'Hari'
            ? DateTime(_anchor.year, _anchor.month, _anchor.day + step)
            : DateTime(_anchor.year, _anchor.month + step);
      });

  String _periodLabel() {
    switch (_mode) {
      case 'Hari':
        return DateFormat('EEE, dd MMM yyyy', 'id_ID').format(_anchor);
      case 'Bulan':
        return DateFormat('MMMM yyyy', 'id_ID').format(_anchor);
      case 'Rentang':
        final r = _dateRange;
        if (r == null) return 'Pilih rentang tanggal';
        return '${DateFormat('dd MMM', 'id_ID').format(r.start)} – ${DateFormat('dd MMM yyyy', 'id_ID').format(r.end)}';
      default:
        return 'Semua transaksi';
    }
  }

  Future<void> _pickRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 5, 12, 31),
      initialDateRange: _dateRange,
      helpText: 'Pilih rentang tanggal transaksi',
      saveText: 'Terapkan',
      cancelText: 'Batal',
    );
    if (picked != null && mounted) {
      setState(() {
        _mode = 'Rentang';
        _dateRange = DateTimeRange(
          start: DateTime(picked.start.year, picked.start.month, picked.start.day),
          end: DateTime(picked.end.year, picked.end.month, picked.end.day),
        );
      });
    }
  }

  Widget _periodBar(BuildContext context) {
    final stepping = _mode == 'Hari' || _mode == 'Bulan';
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Wrap(spacing: 8, children: [
        for (final item in const ['Hari', 'Bulan', 'Semua', 'Rentang'])
          ChoiceChip(
            showCheckmark: false,
            label: Text(item),
            selected: _mode == item,
            onSelected: (_) {
              if (item == 'Rentang' && _dateRange == null) {
                _pickRange();
              } else {
                setState(() => _mode = item);
              }
            },
          ),
      ]),
      const SizedBox(height: 4),
      Row(children: [
        IconButton(
          tooltip: 'Sebelumnya',
          onPressed: stepping ? () => _shift(-1) : null,
          icon: const Icon(Icons.chevron_left_rounded),
        ),
        Expanded(
          child: TextButton(
            onPressed: _mode == 'Rentang' ? _pickRange : null,
            child: Text(_periodLabel(),
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: Theme.of(context).colorScheme.onSurface)),
          ),
        ),
        IconButton(
          tooltip: 'Berikutnya',
          onPressed: stepping ? () => _shift(1) : null,
          icon: const Icon(Icons.chevron_right_rounded),
        ),
      ]),
    ]);
  }

  /// Selisih masuk dan keluar dalam satu hari; transfer tidak dihitung.
  Widget _dayTotal(List<FinanceTransaction> items) {
    var net = 0;
    for (final tx in items) {
      if (tx.type == 'income') net += tx.amount;
      if (tx.type == 'expense') net -= tx.amount;
    }
    if (net == 0) return const SizedBox.shrink();
    return Text('${net > 0 ? '+' : '-'}${_rupiah.format(net.abs())}',
        style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: net > 0 ? AppTheme.income : AppTheme.expense));
  }

  Widget _summaryCard(List<FinanceTransaction> items) {
    var income = 0;
    var expense = 0;
    for (final tx in items) {
      if (tx.type == 'income') income += tx.amount;
      if (tx.type == 'expense') expense += tx.amount;
    }
    final dark = Theme.of(context).brightness == Brightness.dark;
    final inColor = dark ? const Color(0xFF6FD3A5) : AppTheme.income;
    final outColor = dark ? const Color(0xFFFF9DA2) : AppTheme.expense;
    Widget cell(String label, int value, Color color) => Expanded(
          child: Column(children: [
            Text(label, style: const TextStyle(fontSize: 12)),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(_rupiah.format(value),
                  style: TextStyle(
                      fontWeight: FontWeight.w800, fontSize: 14, color: color)),
            ),
          ]),
        );
    final net = income - expense;
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        child: Row(children: [
          cell('Pemasukan', income, inColor),
          cell('Pengeluaran', expense, outColor),
          cell('Selisih', net, net < 0 ? outColor : Theme.of(context).colorScheme.onSurface),
        ]),
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Widget _transactionRow(FinanceTransaction tx) {
    final income = tx.type == 'income';
    final transfer = tx.type == 'transfer';
    final colors = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final color = transfer
        ? colors.primary
        : income
            ? (dark ? const Color(0xFF6FD3A5) : AppTheme.income)
            : (dark ? const Color(0xFFFF9DA2) : AppTheme.expense);
    final time = DateFormat('HH:mm', 'id_ID').format(tx.occurredAt);
    final tile = ListTile(
      onTap: () => _showActions(tx),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12),
      leading: _EmojiBubble(transfer ? '🔁' : _emojiFor(tx.category), size: 36),
      title: Text(tx.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(
          tx.category == null || tx.category!.isEmpty ? time : '$time • ${tx.category}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis),
      trailing: Text(
        '${income ? '+' : transfer ? '' : '-'}${_rupiah.format(tx.amount)}',
        style: AppTheme.display(14, color: color),
      ),
    );
    return Dismissible(
      key: ValueKey('tx-${tx.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        color: AppTheme.expense,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: const Icon(Icons.delete_outline_rounded, color: Colors.white),
      ),
      confirmDismiss: (_) async {
        await _swipeDelete(tx);
        return false;
      },
      child: tile,
    );
  }

  /// Geser untuk hapus; pemasukan dan pengeluaran biasa bisa diurungkan.
  Future<void> _swipeDelete(FinanceTransaction tx) async {
    final db = widget.database;
    final messenger = ScaffoldMessenger.of(context);
    if (tx.type == 'transfer' || await db.isPayment(tx.id)) {
      if (mounted) _confirmDeleteTransaction(context, db, tx);
      return;
    }
    try {
      await db.deleteTransaction(tx.id);
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('$e')));
      return;
    }
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text('"${tx.title}" dihapus'),
        duration: const Duration(seconds: 5),
        action: SnackBarAction(
          label: 'Urungkan',
          onPressed: () async {
            if (tx.type == 'income') {
              await db.addIncome(
                  accountId: tx.accountId,
                  amount: tx.amount,
                  title: tx.title,
                  category: tx.category,
                  date: tx.occurredAt);
            } else {
              await db.addExpense(
                  accountId: tx.accountId,
                  amount: tx.amount,
                  title: tx.title,
                  category: tx.category,
                  date: tx.occurredAt);
            }
          },
        ),
      ));
  }

  // Kamera/galeri mengunci aplikasi, jadi penyimpanan foto tidak boleh
  // bergantung pada halaman ini masih terpasang.
  Future<void> _attachReceipt(String transactionId, ImageSource source) async {
    final store = widget.database.receipts;
    if (store == null) return;
    try {
      final photo = await ImagePicker()
          .pickImage(source: source, maxWidth: 1280, imageQuality: 70);
      if (photo != null) {
        await store.save(transactionId, await photo.readAsBytes());
      }
    } catch (e) {
      debugPrint('Foto struk gagal disimpan: $e');
    }
  }

  Future<void> _showReceipt(String transactionId, Uint8List bytes) =>
      showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Foto struk'),
          content: InteractiveViewer(child: Image.memory(bytes)),
          actions: [
            TextButton(
              onPressed: () async {
                await widget.database.receipts?.delete(transactionId);
                if (dialogContext.mounted) Navigator.pop(dialogContext);
              },
              child: const Text('Hapus foto'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Tutup'),
            ),
          ],
        ),
      );

  Future<void> _showActions(FinanceTransaction tx) async {
    final receipt = await widget.database.receipts?.read(tx.id);
    if (!mounted) return;
    final action = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(tx.title, style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text('${DateFormat('dd MMM yyyy, HH:mm', 'id_ID').format(tx.occurredAt)} • ${_rupiah.format(tx.amount)}'),
            ),
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: const Text('Edit'),
                onTap: () => Navigator.pop(sheetContext, 'edit'),
              ),
            if (receipt != null)
              ListTile(
                leading: const Icon(Icons.receipt_outlined),
                title: const Text('Lihat struk'),
                onTap: () => Navigator.pop(sheetContext, 'view'),
              ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Foto struk dengan kamera'),
              onTap: () => Navigator.pop(sheetContext, 'camera'),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Pilih struk dari galeri'),
              onTap: () => Navigator.pop(sheetContext, 'gallery'),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: const Text('Hapus'),
              onTap: () => Navigator.pop(sheetContext, 'delete'),
            ),
          ],
        )),
      ),
    );
    if (!mounted) return;
    if (action == 'view' && receipt != null) _showReceipt(tx.id, receipt);
    if (action == 'camera') _attachReceipt(tx.id, ImageSource.camera);
    if (action == 'gallery') _attachReceipt(tx.id, ImageSource.gallery);
    if (action == 'edit') _showEditTransactionDialog(context, widget.database, tx);
    if (action == 'delete') _confirmDeleteTransaction(context, widget.database, tx);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Riwayat transaksi', style: AppTheme.display(22)),
        const SizedBox(height: 8),
        TextField(
          controller: _searchController,
          decoration: InputDecoration(
            hintText: 'Cari catatan, kategori, atau jumlah',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: IconButton(
              tooltip: 'Hapus pencarian',
              onPressed: () {
                _searchController.clear();
                setState(() {});
              },
              icon: const Icon(Icons.close),
            ),
            border: const OutlineInputBorder(),
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final item in const [
              ('Semua', Icons.apps_rounded),
              ('Pemasukan', Icons.south_west_rounded),
              ('Pengeluaran', Icons.north_east_rounded),
              ('Transfer', Icons.swap_horiz_rounded),
            ])
              ChoiceChip(
                avatar: Icon(item.$2, size: 18),
                showCheckmark: false,
                label: Text(item.$1),
                selected: _typeFilter == item.$1,
                onSelected: (_) => setState(() => _typeFilter = item.$1),
              ),
          ],
        ),
        const SizedBox(height: 8),
        _periodBar(context),
        const SizedBox(height: 8),
        StreamBuilder<List<FinanceTransaction>>(
          stream: widget.database.watchTransactions(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Text('Gagal memuat riwayat transaksi.');
            }
            final query = _searchController.text.trim().toLowerCase();
            final type = switch (_typeFilter) {
              'Pemasukan' => 'income',
              'Pengeluaran' => 'expense',
              'Transfer' => 'transfer',
              _ => null,
            };
            final items = (snapshot.data ?? []).where((tx) {
              final matchesType = type == null || tx.type == type;
              final matchesSearch = matchesTransaction(
                  query, tx.title, tx.category, tx.amount);
              final range = _activeRange;
              final matchesDate = range == null ||
                  (!tx.occurredAt.isBefore(range.start) &&
                   tx.occurredAt.isBefore(range.end.add(const Duration(days: 1))));
              return matchesType && matchesSearch && matchesDate;
            }).toList();

            if (items.isEmpty) {
              return Column(children: [
                _summaryCard(items),
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: Center(child: Text('Tidak ada data')),
                  ),
                ),
              ]);
            }
            final days = <DateTime, List<FinanceTransaction>>{};
            for (final tx in items) {
              final day = DateTime(tx.occurredAt.year, tx.occurredAt.month, tx.occurredAt.day);
              days.putIfAbsent(day, () => []).add(tx);
            }
            final dates = days.keys.toList()..sort((x, y) => y.compareTo(x));
            final now = DateTime.now();
            final today = DateTime(now.year, now.month, now.day);
            final yesterday = DateTime(now.year, now.month, now.day - 1);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _summaryCard(items),
                for (final day in dates)
                  Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    clipBehavior: Clip.antiAlias,
                    child: Column(children: [
                      Container(
                        width: double.infinity,
                        color: AppTheme.background,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        child: Row(children: [
                          Expanded(
                            child: Text(
                              day == today
                                  ? 'Hari ini'
                                  : day == yesterday
                                      ? 'Kemarin'
                                      : DateFormat('EEEE, dd MMM yyyy', 'id_ID')
                                          .format(day),
                              style: Theme.of(context).textTheme.labelLarge,
                            ),
                          ),
                          _dayTotal(days[day]!),
                        ]),
                      ),
                      for (final tx in days[day]!) _transactionRow(tx),
                    ]),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}
