part of 'dashboard_screen.dart';

class _ReportsPage extends StatelessWidget {
  const _ReportsPage({required this.database});
  final AppDatabase database;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(16),
    children: [FinanceReportsSection(database: database)],
  );
}

class FinanceReportsSection extends StatefulWidget {
  const FinanceReportsSection({super.key, required this.database});

  final AppDatabase database;

  @override
  State<FinanceReportsSection> createState() => _FinanceReportsSectionState();
}

class _FinanceReportsSectionState extends State<FinanceReportsSection> {
  String _period = 'Bulan ini';
  DateTime? _customStart;
  DateTime? _customEnd;
  bool _exporting = false;

  DateTime _periodStart(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    switch (_period) {
      case 'Bulan lalu':
        return DateTime(now.year, now.month - 1);
      case '30 hari':
        return today.subtract(const Duration(days: 29));
      case 'Rentang tanggal':
        return _customStart ?? DateTime(now.year, now.month);
      default:
        return DateTime(now.year, now.month);
    }
  }

  DateTime _periodEnd(DateTime now) {
    if (_period == 'Bulan lalu') return DateTime(now.year, now.month);
    if (_period == 'Rentang tanggal' && _customEnd != null) {
      return DateTime(_customEnd!.year, _customEnd!.month, _customEnd!.day + 1);
    }
    return DateTime(now.year, now.month, now.day + 1);
  }


  Future<void> _chooseRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 10),
      initialDateRange: DateTimeRange(
        start: _customStart ?? DateTime(now.year, now.month, 1),
        end: _customEnd ?? DateTime(now.year, now.month, now.day),
      ),
    );
    if (picked != null) {
      setState(() {
        _customStart = picked.start;
        _customEnd = picked.end;
        _period = 'Rentang tanggal';
      });
    }
  }

  String _dateLabel(DateTime start, DateTime end) =>
      '${DateFormat('dd MMM yyyy', 'id_ID').format(start)} - '
      '${DateFormat('dd MMM yyyy', 'id_ID').format(end.subtract(const Duration(days: 1)))}';

  Future<void> _saveExcel(List<FinanceTransaction> items, int income,
      int expense, int opening, Map<String, int> categories,
      DateTime start, DateTime end) async {
    setState(() => _exporting = true);
    try {
      final book = xls.Excel.createExcel();
      final sheet = book['Laporan Keuangan'];
      sheet.appendRow([xls.TextCellValue('LAPORAN KEUANGAN FINTRACK')]);
      sheet.appendRow([xls.TextCellValue(_dateLabel(start, end))]);
      sheet.appendRow([xls.TextCellValue('Cakupan saldo'), xls.TextCellValue('Seluruh rekening, termasuk arsip')]);
      sheet.appendRow([xls.TextCellValue('Saldo awal (Rp)'), xls.IntCellValue(opening)]);
      sheet.appendRow([xls.TextCellValue('Pemasukan (Rp)'), xls.IntCellValue(income)]);
      sheet.appendRow([xls.TextCellValue('Pengeluaran (Rp)'), xls.IntCellValue(expense)]);
      sheet.appendRow([xls.TextCellValue('Saldo akhir (Rp)'), xls.IntCellValue(opening + income - expense)]);
      sheet.appendRow([]);
      sheet.appendRow([xls.TextCellValue('REKAP PENGELUARAN PER KATEGORI')]);
      sheet.appendRow([xls.TextCellValue('Kategori'), xls.TextCellValue('Total (Rp)')]);
      final sortedCategories = categories.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      for (final entry in sortedCategories) {
        sheet.appendRow([
          xls.TextCellValue(entry.key),
          xls.IntCellValue(entry.value),
        ]);
      }
      sheet.appendRow([]);
      sheet.appendRow([
        xls.TextCellValue('Tanggal'), xls.TextCellValue('Jenis'),
        xls.TextCellValue('Keterangan'), xls.TextCellValue('Kategori'),
        xls.TextCellValue('Nominal (Rp)'),
      ]);
      final sorted = [...items]..sort((x, y) => x.occurredAt.compareTo(y.occurredAt));
      for (final tx in sorted) {
        sheet.appendRow([
          xls.TextCellValue(DateFormat('yyyy-MM-dd').format(tx.occurredAt)),
          xls.TextCellValue(tx.type == 'income' ? 'Pemasukan' : 'Pengeluaran'),
          xls.TextCellValue(tx.title),
          xls.TextCellValue(tx.category ?? 'Tanpa kategori'),
          xls.IntCellValue(tx.amount),
        ]);
      }
      final bytes = book.encode();
      if (bytes == null) throw StateError('Gagal membuat file Excel.');
      final stamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
      await FilePicker.platform.saveFile(
        dialogTitle: 'Simpan laporan Excel',
        fileName: 'fintrack_laporan_$stamp.xlsx',
        type: FileType.custom,
        allowedExtensions: ['xlsx'],
        bytes: Uint8List.fromList(bytes),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ekspor Excel gagal: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _savePdf(List<FinanceTransaction> items, int income,
      int expense, int opening, Map<String, int> categories,
      DateTime start, DateTime end) async {
    setState(() => _exporting = true);
    try {
      final doc = pw.Document();
      final detail = <List<String>>[
        ['Tanggal', 'Jenis', 'Keterangan', 'Kategori', 'Nominal (Rp)'],
        ...([...items]..sort((x, y) => x.occurredAt.compareTo(y.occurredAt)))
            .map((tx) => [
              DateFormat('dd/MM/yy').format(tx.occurredAt),
              tx.type == 'income' ? 'Masuk' : 'Keluar',
              tx.title, tx.category ?? '-',
              _rupiah.format(tx.amount),
            ]),
      ];
      final sortedCategories = categories.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      final categoryRows = <List<String>>[
        ['Kategori', 'Total pengeluaran'],
        ...sortedCategories.map((entry) => [
          entry.key,
          _rupiah.format(entry.value),
        ]),
      ];
      const accent = PdfColors.pink700;
      const soft = PdfColors.grey100;
      final net = income - expense;
      pw.Widget box(String label, String value, PdfColor color) => pw.Expanded(
            child: pw.Container(
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(
                color: soft,
                borderRadius: pw.BorderRadius.circular(6),
              ),
              child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                pw.Text(label,
                    style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
                pw.SizedBox(height: 4),
                pw.Text(value,
                    style: pw.TextStyle(
                        fontSize: 13, fontWeight: pw.FontWeight.bold, color: color)),
              ]),
            ),
          );
      pw.Widget heading(String text) => pw.Padding(
            padding: const pw.EdgeInsets.only(top: 18, bottom: 8),
            child: pw.Text(text,
                style: pw.TextStyle(
                    fontSize: 13, fontWeight: pw.FontWeight.bold, color: accent)),
          );
      final totalExpense = sortedCategories.fold<int>(0, (s, e) => s + e.value);
      doc.addPage(pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(36, 36, 36, 40),
        header: (context) => pw.Container(
          padding: const pw.EdgeInsets.only(bottom: 8),
          margin: const pw.EdgeInsets.only(bottom: 10),
          decoration: const pw.BoxDecoration(
              border: pw.Border(bottom: pw.BorderSide(color: accent, width: 1.5))),
          child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Text('Laporan Keuangan',
                    style: pw.TextStyle(
                        fontSize: 20, fontWeight: pw.FontWeight.bold, color: accent)),
                pw.Text(_dateLabel(start, end),
                    style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
              ]),
        ),
        footer: (context) => pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                  'FinTrack Paday - dibuat ${DateFormat('d MMM yyyy', 'id_ID').format(DateTime.now())}',
                  style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600)),
              pw.Text('Halaman ${context.pageNumber} dari ${context.pagesCount}',
                  style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600)),
            ]),
        build: (context) => [
          pw.Row(children: [
            box('Pemasukan', _rupiah.format(income), PdfColors.green800),
            pw.SizedBox(width: 8),
            box('Pengeluaran', _rupiah.format(expense), PdfColors.red800),
            pw.SizedBox(width: 8),
            box('Selisih', _rupiah.format(net),
                net < 0 ? PdfColors.red800 : PdfColors.green800),
          ]),
          pw.SizedBox(height: 8),
          pw.Row(children: [
            box('Saldo awal', _rupiah.format(opening), PdfColors.grey900),
            pw.SizedBox(width: 8),
            box('Saldo akhir', _rupiah.format(opening + net), PdfColors.grey900),
          ]),
          pw.SizedBox(height: 4),
          pw.Text('Saldo mencakup seluruh rekening, termasuk arsip.',
              style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600)),
          heading('Pengeluaran per kategori'),
          if (totalExpense == 0)
            pw.Text('Belum ada pengeluaran pada periode ini.',
                style: const pw.TextStyle(fontSize: 10))
          else
            for (final entry in sortedCategories)
              pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 5),
                child: pw.Row(children: [
                  pw.SizedBox(
                      width: 110,
                      child: pw.Text(entry.key, style: const pw.TextStyle(fontSize: 10))),
                  pw.Expanded(
                    child: pw.Stack(children: [
                      pw.Container(height: 8, color: soft),
                      pw.Container(
                          height: 8,
                          width: 260 * entry.value / totalExpense,
                          color: accent),
                    ]),
                  ),
                  pw.SizedBox(
                    width: 120,
                    child: pw.Text(
                        '${_rupiah.format(entry.value)}  ${(entry.value * 100 / totalExpense).round()}%',
                        textAlign: pw.TextAlign.right,
                        style: const pw.TextStyle(fontSize: 10)),
                  ),
                ]),
              ),
          heading('Rincian transaksi'),
          pw.TableHelper.fromTextArray(
            data: detail,
            headerStyle: pw.TextStyle(
                fontSize: 9, fontWeight: pw.FontWeight.bold, color: PdfColors.white),
            headerDecoration: const pw.BoxDecoration(color: accent),
            cellStyle: const pw.TextStyle(fontSize: 9),
            oddRowDecoration: const pw.BoxDecoration(color: soft),
            cellAlignments: {4: pw.Alignment.centerRight},
            cellPadding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 4),
          ),
        ],
      ));
      final bytes = await doc.save();
      final stamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
      await FilePicker.platform.saveFile(
        dialogTitle: 'Simpan laporan PDF',
        fileName: 'fintrack_laporan_$stamp.pdf',
        type: FileType.custom,
        allowedExtensions: ['pdf'],
        bytes: bytes,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ekspor PDF gagal: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final start = _periodStart(now);
    final end = _periodEnd(now);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DropdownButtonFormField<String>(isExpanded: true, 
          initialValue: _period,
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.date_range_rounded), labelText: 'Periode laporan',
            border: OutlineInputBorder(),
          ),
          items: const ['Bulan ini', 'Bulan lalu', '30 hari', 'Rentang tanggal']
              .map((value) => DropdownMenuItem(value: value, child: Text(value)))
              .toList(),
          onChanged: (value) {
            if (value == 'Rentang tanggal') { _chooseRange(); }
            else { setState(() => _period = value ?? 'Bulan ini'); }
          },
        ),
        if (_period == 'Rentang tanggal' && _customStart != null && _customEnd != null)
          Align(alignment: Alignment.centerLeft, child: TextButton.icon(
            onPressed: _chooseRange,
            icon: const Icon(Icons.date_range),
            label: Text(_dateLabel(start, end)),
          )),
        const SizedBox(height: 8),
        StreamBuilder<List<FinanceTransaction>>(
          stream: widget.database.watchTransactions(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Card(child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('Laporan tidak dapat dimuat.'),
              ));
            }
            final allTransactions = snapshot.data ?? [];
            final transactions = allTransactions.where((tx) =>
              tx.type != 'transfer' &&
              !tx.occurredAt.isBefore(start) &&
              tx.occurredAt.isBefore(end)
            ).toList();

            var income = 0;
            var expense = 0;
            final expenseByCategory = <String, int>{};
            for (final tx in transactions) {
              if (tx.type == 'income') {
                income += tx.amount;
              } else if (tx.type == 'expense') {
                expense += tx.amount;
                final category = (tx.category == null || tx.category!.isEmpty)
                    ? 'Tanpa kategori'
                    : parentCategory(tx.category!);
                expenseByCategory[category] = (expenseByCategory[category] ?? 0) + tx.amount;
              }
            }
            final days = List<DateTime>.generate(7, (index) {
              final today = DateTime(now.year, now.month, now.day);
              return today.subtract(Duration(days: 6 - index));
            });
            final dailyIncome = <int>[];
            final dailyExpense = <int>[];
            for (final day in days) {
              var dayIncome = 0;
              var dayExpense = 0;
              for (final tx in allTransactions) {
                if (tx.type != 'transfer' &&
                    tx.occurredAt.year == day.year &&
                    tx.occurredAt.month == day.month &&
                    tx.occurredAt.day == day.day) {
                  if (tx.type == 'income') dayIncome += tx.amount;
                  if (tx.type == 'expense') dayExpense += tx.amount;
                }
              }
              dailyIncome.add(dayIncome);
              dailyExpense.add(dayExpense);
            }
            final categories = expenseByCategory.entries.toList()
              ..sort((a, b) => b.value.compareTo(a.value));
            final net = income - expense;
            final openingFlow = allTransactions.where((tx) =>
              tx.type != 'transfer' && tx.occurredAt.isBefore(start)
            ).fold<int>(0, (sum, tx) =>
              sum + (tx.type == 'income' ? tx.amount : -tx.amount));
            final openingAccounts = widget.database.getAllAccounts();

            return Column(
              children: [
                _CategoryDonut(entries: categories, total: expense),
                FutureBuilder<List<Account>>(
                  future: openingAccounts,
                  builder: (context, accountSnapshot) {
                    final opening = (accountSnapshot.data ?? const <Account>[])
                      .fold<int>(0, (sum, account) => sum + account.openingBalance)
                      + openingFlow;
                    return Column(children: [
                      Wrap(spacing: 8, runSpacing: 8, children: [
                        OutlinedButton.icon(
                          onPressed: _exporting ? null : () => _saveExcel(
                            transactions, income, expense, opening,
                            expenseByCategory, start, end),
                          icon: const Icon(Icons.table_view),
                          label: const Text('Ekspor Excel'),
                        ),
                        OutlinedButton.icon(
                          onPressed: _exporting ? null : () => _savePdf(
                            transactions, income, expense, opening,
                            expenseByCategory, start, end),
                          icon: const Icon(Icons.picture_as_pdf),
                          label: const Text('Ekspor PDF'),
                        ),
                      ]),
                      if (_exporting) const Padding(
                        padding: EdgeInsets.only(top: 8),
                        child: LinearProgressIndicator(),
                      ),
                      Card(child: ListTile(
                        title: const Text('Saldo awal periode'),
                        subtitle: const Text('Gabungan seluruh rekening, termasuk arsip'),
                        trailing: Text(_rupiah.format(opening)),
                      )),
                      Card(child: ListTile(
                        title: const Text('Saldo akhir periode'),
                        subtitle: const Text('Saldo awal ditambah arus kas bersih periode'),
                        trailing: Text(_rupiah.format(opening + net)),
                      )),
                    ]);
                  },
                ),
                Row(
                  children: [
                    Expanded(child: _ReportMetric(
                      title: 'Pemasukan',
                      amount: income,
                      color: Colors.green,
                    )),
                    const SizedBox(width: 8),
                    Expanded(child: _ReportMetric(
                      title: 'Pengeluaran',
                      amount: expense,
                      color: Colors.red,
                    )),
                  ],
                ),
                const SizedBox(height: 8),
                Card(
                  child: ListTile(
                    title: const Text('Selisih pemasukan - pengeluaran'),
                    subtitle: Text(_period),
                    trailing: Text(
                      _rupiah.format(net),
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: net >= 0 ? Colors.green : Colors.red,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Aktivitas 7 hari terakhir',
                          style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 12),
                        SizedBox(
                          height: 150,
                          width: double.infinity,
                          child: CustomPaint(
                            painter: _DailyFinanceChartPainter(
                              income: dailyIncome,
                              expense: dailyExpense,
                              incomeColor: Colors.green,
                              expenseColor: Colors.red,
                              gridColor: Theme.of(context).dividerColor,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: days.map((day) => Text(
                            DateFormat('E', 'id_ID').format(day),
                            style: Theme.of(context).textTheme.bodySmall,
                          )).toList(),
                        ),
                        const SizedBox(height: 12),
                        const Wrap(
                          spacing: 16,
                          children: [
                            _ChartLegend(color: Colors.green, label: 'Pemasukan'),
                            _ChartLegend(color: Colors.red, label: 'Pengeluaran'),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

/// Donat pengeluaran per kategori diikuti daftarnya.
class _CategoryDonut extends StatelessWidget {
  const _CategoryDonut({required this.entries, required this.total});
  final List<MapEntry<String, int>> entries;
  final int total;

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty || total <= 0) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 20),
        child: Text('Belum ada pengeluaran pada periode ini.'),
      );
    }
    final colors = [
      Theme.of(context).colorScheme.primary,
      const Color(0xFFB98F6E),
      const Color(0xFF6F829B),
      const Color(0xFF7E9C8A),
      AppTheme.amber,
      const Color(0xFF6B6660),
    ];
    return Column(children: [
      SizedBox(
        width: 180,
        height: 180,
        child: Stack(alignment: Alignment.center, children: [
          CustomPaint(
            size: const Size(180, 180),
            painter: _DonutPainter(
                [for (final e in entries) e.value], colors, AppTheme.line),
          ),
          SizedBox(
            width: 100,
            child: FittedBox(child: Text(_rupiah.format(total), style: AppTheme.display(22))),
          ),
        ]),
      ),
      const SizedBox(height: 14),
      for (var i = 0; i < entries.length; i++) ...[
        const Divider(height: 1),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: Row(children: [
            CircleAvatar(radius: 4, backgroundColor: colors[i % colors.length]),
            const SizedBox(width: 10),
            Expanded(child: Text(entries[i].key, maxLines: 1, overflow: TextOverflow.ellipsis)),
            Text('${(entries[i].value * 100 / total).round()}%',
                style: TextStyle(fontSize: 12, color: AppTheme.muted)),
            const SizedBox(width: 10),
            Text(_rupiah.format(entries[i].value), style: AppTheme.display(18)),
          ]),
        ),
      ],
      const SizedBox(height: 14),
    ]);
  }
}

class _ReportMetric extends StatelessWidget {
  const _ReportMetric({
    required this.title,
    required this.amount,
    required this.color,
  });

  final String title;
  final int amount;
  final Color color;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 8),
          Text(
            _rupiah.format(amount),
            style: TextStyle(color: color, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    ),
  );
}

class _ChartLegend extends StatelessWidget {
  const _ChartLegend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(width: 10, height: 10, decoration: BoxDecoration(
        color: color, borderRadius: BorderRadius.circular(2),
      )),
      const SizedBox(width: 5),
      Text(label, style: Theme.of(context).textTheme.bodySmall),
    ],
  );
}

class _DailyFinanceChartPainter extends CustomPainter {
  _DailyFinanceChartPainter({
    required this.income,
    required this.expense,
    required this.incomeColor,
    required this.expenseColor,
    required this.gridColor,
  });

  final List<int> income;
  final List<int> expense;
  final Color incomeColor;
  final Color expenseColor;
  final Color gridColor;

  @override
  void paint(Canvas canvas, Size size) {
    const top = 8.0;
    const bottom = 8.0;
    final chartHeight = size.height - top - bottom;
    final incomeMax = income.reduce((a, b) => a > b ? a : b);
    final expenseMax = expense.reduce((a, b) => a > b ? a : b);
    final maxValue = math.max(1, math.max(incomeMax, expenseMax));
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 0.7;
    for (var line = 0; line <= 3; line++) {
      final y = top + chartHeight * line / 3;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final slotWidth = size.width / 7;
    final barWidth = math.min(10.0, slotWidth * 0.27);
    final incomePaint = Paint()..color = incomeColor;
    final expensePaint = Paint()..color = expenseColor;
    for (var i = 0; i < 7; i++) {
      final center = slotWidth * (i + 0.5);
      final incomeHeight = chartHeight * income[i] / maxValue;
      final expenseHeight = chartHeight * expense[i] / maxValue;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(center - barWidth - 1, top + chartHeight - incomeHeight, barWidth, incomeHeight),
          const Radius.circular(3),
        ),
        incomePaint,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(center + 1, top + chartHeight - expenseHeight, barWidth, expenseHeight),
          const Radius.circular(3),
        ),
        expensePaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DailyFinanceChartPainter oldDelegate) =>
      oldDelegate.income != income ||
      oldDelegate.expense != expense ||
      oldDelegate.incomeColor != incomeColor ||
      oldDelegate.expenseColor != expenseColor ||
      oldDelegate.gridColor != gridColor;
}
