part of 'dashboard_screen.dart';

/// Geser kiri/kanan untuk pindah bulan, dengan gerak masuk yang halus.
class _MonthSwipe extends StatefulWidget {
  const _MonthSwipe(
      {required this.month, required this.onShift, required this.child});
  final DateTime month;
  final ValueChanged<int> onShift;
  final Widget child;

  @override
  State<_MonthSwipe> createState() => _MonthSwipeState();
}

class _MonthSwipeState extends State<_MonthSwipe>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 300), value: 1);
  int _dir = 1;
  double _dx = 0;

  @override
  void didUpdateWidget(_MonthSwipe old) {
    super.didUpdateWidget(old);
    if (old.month != widget.month) {
      _dir = widget.month.isAfter(old.month) ? 1 : -1;
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.translucent,
        onHorizontalDragStart: (_) => _dx = 0,
        onHorizontalDragUpdate: (d) => _dx += d.delta.dx,
        onHorizontalDragEnd: (d) {
          final v = d.primaryVelocity ?? 0;
          if (v < -300 || _dx < -80) widget.onShift(1);
          if (v > 300 || _dx > 80) widget.onShift(-1);
        },
        child: AnimatedBuilder(
          animation: _c,
          child: widget.child,
          builder: (context, child) {
            final t = Curves.easeOutCubic.transform(_c.value);
            return Opacity(
              opacity: 0.25 + 0.75 * t,
              child: Transform.translate(
                  offset: Offset(_dir * (1 - t) * 56, 0), child: child),
            );
          },
        ),
      );
}

/// Muncul pelan dari bawah; hanya sekali, jadi aman untuk tes.
class _FadeIn extends StatelessWidget {
  const _FadeIn({required this.child, this.delay = 0});
  final Widget child;
  final int delay;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: Duration(milliseconds: 380 + delay),
        curve: Interval(delay / (380 + delay), 1, curve: Curves.easeOutCubic),
        builder: (context, t, child) => Opacity(
          opacity: t,
          child: Transform.translate(offset: Offset(0, (1 - t) * 14), child: child),
        ),
        child: child,
      );
}

/// Periode yang dipilih pengguna: satu bulan, atau rentang tanggal.
typedef _Period = ({String label, DateTimeRange? range, DateTime? month});

DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// Dialog loncat ke bulan dan tahun tertentu.
Future<DateTime?> _pickMonth(BuildContext context, DateTime current) {
  var year = current.year;
  return showDialog<DateTime>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: Row(children: [
          IconButton(
              tooltip: 'Tahun sebelumnya',
              onPressed: () => setState(() => year--),
              icon: const Icon(Icons.chevron_left_rounded)),
          Expanded(
              child: Text('$year',
                  textAlign: TextAlign.center, style: AppTheme.display(18))),
          IconButton(
              tooltip: 'Tahun berikutnya',
              onPressed: () => setState(() => year++),
              icon: const Icon(Icons.chevron_right_rounded)),
        ]),
        content: Wrap(spacing: 8, runSpacing: 8, children: [
          for (var m = 1; m <= 12; m++)
            ChoiceChip(
              showCheckmark: false,
              label: Text(DateFormat('MMM', 'id_ID').format(DateTime(year, m))),
              selected: current.year == year && current.month == m,
              onSelected: (_) =>
                  Navigator.pop(dialogContext, DateTime(year, m)),
            ),
        ]),
      ),
    ),
  );
}

/// Pilihan periode cepat: hari ini, minggu ini, 30 hari, bulan, rentang.
Future<_Period?> _pickPeriod(BuildContext context, DateTime month) async {
  final now = _dateOnly(DateTime.now());
  final choice = await showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) => SafeArea(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        for (final (key, label, icon) in const [
          ('today', 'Hari ini', Icons.today_outlined),
          ('week', 'Minggu ini', Icons.view_week_outlined),
          ('30', '30 hari terakhir', Icons.date_range_outlined),
          ('month', 'Pilih bulan', Icons.calendar_view_month_outlined),
          ('range', 'Rentang tanggal', Icons.edit_calendar_outlined),
        ])
          ListTile(
            leading: Icon(icon),
            title: Text(label),
            onTap: () => Navigator.pop(sheetContext, key),
          ),
      ]),
    ),
  );
  if (choice == null || !context.mounted) return null;
  switch (choice) {
    case 'today':
      return (label: 'Hari ini', range: DateTimeRange(start: now, end: now), month: null);
    case 'week':
      final start = now.subtract(Duration(days: now.weekday - 1));
      return (label: 'Minggu ini', range: DateTimeRange(start: start, end: now), month: null);
    case '30':
      return (
        label: '30 hari terakhir',
        range: DateTimeRange(start: now.subtract(const Duration(days: 29)), end: now),
        month: null
      );
    case 'month':
      final picked = await _pickMonth(context, month);
      if (picked == null) return null;
      return (label: DateFormat('MM/yyyy').format(picked), range: null, month: picked);
    default:
      final range = await showDateRangePicker(
        context: context,
        firstDate: DateTime(2015),
        lastDate: DateTime(now.year + 1, 12, 31),
        initialDateRange: DateTimeRange(start: DateTime(month.year, month.month), end: now),
      );
      if (range == null) return null;
      final f = DateFormat('d/M');
      return (
        label: '${f.format(range.start)} - ${f.format(range.end)}',
        range: DateTimeRange(start: _dateOnly(range.start), end: _dateOnly(range.end)),
        month: null
      );
  }
}

/// Detail satu rekening: ringkasan periode, analisis saldo, dan mutasi.
class _AccountDetailPage extends StatefulWidget {
  const _AccountDetailPage({required this.database, required this.account});
  final AppDatabase database;
  final Account account;

  @override
  State<_AccountDetailPage> createState() => _AccountDetailPageState();
}

class _AccountDetailPageState extends State<_AccountDetailPage> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  DateTimeRange? _range;
  String? _rangeLabel;
  bool _analysis = false;
  bool _trend = false;
  bool _searching = false;
  String _query = '';
  final _collapsed = <DateTime>{};

  void _shift(int step) => setState(() {
        final base = _range?.start ?? _month;
        _month = DateTime(base.year, base.month + step);
        _range = null;
        _collapsed.clear();
      });

  Future<void> _choosePeriod() async {
    final p = await _pickPeriod(context, _month);
    if (p == null) return;
    setState(() {
      _collapsed.clear();
      if (p.month != null) {
        _month = p.month!;
        _range = null;
        _rangeLabel = null;
      } else {
        _range = p.range;
        _rangeLabel = p.label;
      }
    });
  }

  /// Samakan saldo aplikasi dengan saldo sebenarnya; selisih dicatat otomatis.
  Future<void> _correctBalance(Account account, int balance) async {
    final controller = TextEditingController(text: formatThousands(balance));
    final target = await showDialog<int>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Koreksi saldo'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('Saldo di aplikasi ${_money(balance)}. Isi saldo sebenarnya di '
              '${account.name}; selisihnya dicatat sebagai penyesuaian.'),
          const SizedBox(height: 12),
          TextField(
            controller: controller,
            autofocus: true,
            keyboardType: TextInputType.number,
            inputFormatters: const [RupiahInputFormatter()],
            decoration: const InputDecoration(labelText: 'Saldo sebenarnya (Rp)'),
          ),
        ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal')),
          FilledButton(
            onPressed: () => Navigator.pop(
                dialogContext,
                int.tryParse(
                    controller.text.replaceAll(RegExp(r'[^0-9]'), ''))),
            child: const Text('Koreksi'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (target == null || !mounted) return;
    final diff = target - balance;
    final messenger = ScaffoldMessenger.of(context);
    if (diff == 0) {
      messenger.showSnackBar(const SnackBar(content: Text('Saldo sudah sesuai.')));
      return;
    }
    final db = widget.database;
    if (diff > 0) {
      await db.addIncome(
          accountId: account.id,
          amount: diff,
          title: 'Koreksi saldo',
          category: 'Lainnya');
    } else {
      await db.addExpense(
          accountId: account.id,
          amount: -diff,
          title: 'Koreksi saldo',
          category: 'Lainnya');
    }
    messenger.showSnackBar(SnackBar(
        content: Text(
            'Saldo dikoreksi ${diff > 0 ? '+' : '-'}${_money(diff.abs())}.')));
  }

  @override
  Widget build(BuildContext context) {
    final db = widget.database;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
            tooltip: 'Tutup',
            icon: const Icon(Icons.close_rounded),
            onPressed: () => Navigator.of(context).maybePop()),
        title: const Text('Detail akun'),
        centerTitle: true,
        actions: [
          IconButton(
              tooltip: 'Cari transaksi',
              icon: Icon(_searching ? Icons.search_off_rounded : Icons.search_rounded),
              onPressed: () => setState(() {
                    _searching = !_searching;
                    _query = '';
                    if (_searching) _analysis = false;
                  })),
          IconButton(
              tooltip: 'Edit rekening',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () =>
                  _showAccountDialog(context, db, account: widget.account)),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Catat transaksi',
        onPressed: () => _openCatat(context, db),
        child: const Icon(Icons.edit_rounded),
      ),
      body: StreamBuilder<List<Account>>(
        stream: db.watchAccounts(),
        builder: (context, accounts) {
          final account = (accounts.data ?? const <Account>[]).firstWhere(
              (a) => a.id == widget.account.id,
              orElse: () => widget.account);
          return StreamBuilder<int>(
            stream: db.watchAccountBalance(account.id),
            builder: (context, balance) =>
                StreamBuilder<List<(FinanceTransaction, int)>>(
              stream: db.watchAccountLedger(account.id),
              builder: (context, ledger) => _content(
                  context, account, balance.data ?? 0,
                  ledger.data ?? const <(FinanceTransaction, int)>[]),
            ),
          );
        },
      ),
    );
  }

  Widget _content(BuildContext context, Account account, int balance,
      List<(FinanceTransaction, int)> ledger) {
    final moves = withRunningBalance<FinanceTransaction>(balance, [
      for (final (tx, delta) in ledger) (tx.occurredAt, delta, tx),
    ]);
    final start = _range?.start ?? DateTime(_month.year, _month.month);
    final end = _range?.end ?? DateTime(_month.year, _month.month + 1, 0);
    final endExclusive = DateTime(end.year, end.month, end.day + 1);
    final inPeriod = [
      for (final m in moves)
        if (!m.at.isBefore(start) && m.at.isBefore(endExclusive)) m
    ];
    var income = 0;
    var expense = 0;
    for (final m in inPeriod) {
      if (m.delta >= 0) {
        income += m.delta;
      } else {
        expense += -m.delta;
      }
    }
    final total = income + expense;
    final q = _query.trim().toLowerCase();
    final shown = [
      for (final m in inPeriod)
        if (q.isEmpty ||
            m.tx.title.toLowerCase().contains(q) ||
            (m.tx.category ?? '').toLowerCase().contains(q))
          m
    ];
    final byDay = <DateTime, List<AccountMove<FinanceTransaction>>>{};
    for (final m in shown) {
      byDay.putIfAbsent(_dateOnly(m.at), () => []).add(m);
    }
    final days = byDay.keys.toList()..sort((a, b) => b.compareTo(a));
    final daily = dailyBalancesBetween(
        balance, [for (final m in moves) (m.at, m.delta)], start, end);
    final primary = Theme.of(context).colorScheme.primary;

    Widget pill(String label, int value, Color color) => Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Row(children: [
            SizedBox(
                width: 64,
                child: Text(label, style: const TextStyle(fontSize: 14))),
            Expanded(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                    color: AppTheme.background,
                    borderRadius: BorderRadius.circular(22)),
                child: Row(children: [
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(_money(value),
                          style: TextStyle(
                              fontWeight: FontWeight.w700, color: color)),
                    ),
                  ),
                  Text(total == 0 ? '0%' : '${(value * 100 / total).round()}%',
                      style: TextStyle(fontSize: 12, color: AppTheme.muted)),
                ]),
              ),
            ),
          ]),
        );

    final header = Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          color: primary.withValues(alpha: 0.12),
          child: Text(account.type,
              style: TextStyle(fontSize: 13, color: AppTheme.muted)),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(children: [
            Row(children: [
              _EmojiBubble(_accountEmojis[account.type] ?? '👛',
                  tint: _accountTints[account.type]),
              const SizedBox(width: 12),
              Expanded(
                  child: Text(account.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.display(16))),
              const SizedBox(width: 8),
              Flexible(
                child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(_money(balance), style: AppTheme.display(17))),
                  Text('IDR',
                      style: TextStyle(fontSize: 12, color: AppTheme.muted)),
                ]),
              ),
            ]),
            const Divider(height: 24),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              IconButton(
                  tooltip: 'Bulan sebelumnya',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _shift(-1),
                  icon: const Icon(Icons.chevron_left_rounded)),
              Flexible(
                child: InkWell(
                  key: const Key('pilih-periode'),
                  borderRadius: BorderRadius.circular(12),
                  onTap: _choosePeriod,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                              _rangeLabel != null && _range != null
                                  ? _rangeLabel!
                                  : DateFormat('MM/yyyy').format(_month),
                              style: AppTheme.display(16)),
                        ),
                      ),
                      Icon(Icons.arrow_drop_down_rounded, color: primary),
                    ]),
                  ),
                ),
              ),
              IconButton(
                  tooltip: 'Bulan berikutnya',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _shift(1),
                  icon: const Icon(Icons.chevron_right_rounded)),
            ]),
            pill('Masuk', income, AppTheme.income),
            pill('Keluar', expense, AppTheme.expense),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => _correctBalance(account, balance),
                icon: const Icon(Icons.balance_rounded, size: 18),
                label: const Text('Koreksi saldo'),
              ),
            ),
          ]),
        ),
      ]),
    );

    Widget segment(String label, bool selected, VoidCallback onTap) => Expanded(
          child: GestureDetector(
            onTap: onTap,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOut,
              padding: const EdgeInsets.symmetric(vertical: 10),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                  color: selected ? primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(22)),
              child: Text(label,
                  style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: selected ? Colors.white : primary)),
            ),
          ),
        );

    final toggle = Center(
      child: Container(
        width: 240,
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
            color: primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(24)),
        child: Row(children: [
          segment('Analisis', _analysis, () => setState(() {
                _analysis = true;
                _searching = false;
                _query = '';
              })),
          segment('Detail', !_analysis, () => setState(() => _analysis = false)),
        ]),
      ),
    );

    return _MonthSwipe(
      month: _range?.start ?? _month,
      onShift: _shift,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        children: [
          _FadeIn(child: header),
          const SizedBox(height: 14),
          toggle,
          if (_searching) ...[
            const SizedBox(height: 12),
            TextField(
              autofocus: true,
              decoration: const InputDecoration(
                  hintText: 'Cari nama atau kategori',
                  prefixIcon: Icon(Icons.search_rounded)),
              onChanged: (v) => setState(() => _query = v),
            ),
          ],
          const SizedBox(height: 14),
          AnimatedSize(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: _analysis
                ? _analysisView(context, daily, start, byDay, days)
                : _detailView(context, byDay, days),
          ),
        ],
      ),
    );
  }

  Widget _detailView(BuildContext context,
      Map<DateTime, List<AccountMove<FinanceTransaction>>> byDay,
      List<DateTime> days) {
    if (days.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(28),
        child: Text(
            _query.isEmpty
                ? 'Belum ada transaksi di periode ini.'
                : 'Tidak ada transaksi yang cocok.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppTheme.muted)),
      );
    }
    return Column(children: [
      for (final day in days) _dayCard(context, day, byDay[day]!),
    ]);
  }

  Widget _dayCard(BuildContext context, DateTime date,
      List<AccountMove<FinanceTransaction>> items) {
    final open = !_collapsed.contains(date);
    var masuk = 0;
    var keluar = 0;
    for (final m in items) {
      if (m.delta >= 0) {
        masuk += m.delta;
      } else {
        keluar += -m.delta;
      }
    }
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: Column(children: [
        InkWell(
          onTap: () => setState(
              () => open ? _collapsed.add(date) : _collapsed.remove(date)),
          child: Container(
            color: AppTheme.background,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(children: [
              AnimatedRotation(
                turns: open ? 0 : -0.25,
                duration: const Duration(milliseconds: 200),
                child: Icon(Icons.arrow_drop_down_rounded,
                    color: Theme.of(context).colorScheme.primary),
              ),
              const SizedBox(width: 4),
              Text(DateFormat('EEE, dd/MM', 'id_ID').format(date),
                  style: TextStyle(fontSize: 13, color: AppTheme.muted)),
              const SizedBox(width: 8),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                      'Keluar:${_money(keluar)}  Masuk:${_money(masuk)}',
                      style: TextStyle(fontSize: 12, color: AppTheme.muted)),
                ),
              ),
            ]),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: open
              ? Column(children: [
                  for (final m in items) _moveTile(context, m),
                ])
              : const SizedBox(width: double.infinity),
        ),
      ]),
    );
  }

  Widget _moveTile(BuildContext context, AccountMove<FinanceTransaction> m) {
    final tx = m.tx;
    final emoji = tx.type == 'transfer' ? '🔁' : _emojiFor(tx.category);
    final tint = tx.type == 'transfer' ? null : _tintFor(tx.category ?? tx.title);
    final sub = tx.type == 'transfer' ? 'Transfer' : (tx.category ?? '');
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(children: [
        _EmojiBubble(emoji, tint: tint),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(tx.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600)),
            if (sub.isNotEmpty)
              Text(sub,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: AppTheme.muted)),
          ]),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                  '${m.delta < 0 ? '-' : '+'}${_money(m.delta.abs())}',
                  style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: m.delta < 0 ? AppTheme.expense : AppTheme.income)),
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text('Saldo: ${_money(m.balanceAfter)}',
                  style: TextStyle(fontSize: 11, color: AppTheme.muted)),
            ),
          ]),
        ),
      ]),
    );
  }

  Widget _analysisView(
      BuildContext context,
      List<int> daily,
      DateTime start,
      Map<DateTime, List<AccountMove<FinanceTransaction>>> byDay,
      List<DateTime> days) {
    final primary = Theme.of(context).colorScheme.primary;
    final count = daily.length;
    final masuk = List<int>.filled(count, 0);
    final keluar = List<int>.filled(count, 0);
    for (final e in byDay.entries) {
      final i = e.key.difference(start).inDays;
      if (i < 0 || i >= count) continue;
      for (final m in e.value) {
        if (m.delta >= 0) {
          masuk[i] += m.delta;
        } else {
          keluar[i] += -m.delta;
        }
      }
    }
    final short = DateFormat('d/M');
    Widget choice(String label, bool selected, VoidCallback onTap) =>
        GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
            decoration: BoxDecoration(
                color: selected ? primary.withValues(alpha: 0.16) : null,
                borderRadius: BorderRadius.circular(18)),
            child: Text(label,
                style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: selected ? primary : AppTheme.muted)),
          ),
        );
    DateTime at(int i) => DateTime(start.year, start.month, start.day + i);
    final ticks = {
      0,
      (count - 1) ~/ 4,
      (count - 1) ~/ 2,
      (count - 1) * 3 ~/ 4,
      count - 1,
    }.toList()
      ..sort();
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            choice('Aset', !_trend, () => setState(() => _trend = false)),
            choice('Tren', _trend, () => setState(() => _trend = true)),
          ]),
          const SizedBox(height: 12),
          SizedBox(
            height: 150,
            width: double.infinity,
            child: TweenAnimationBuilder<double>(
              key: ValueKey('$_trend-$start-$count'),
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeOutCubic,
              builder: (context, t, _) => ClipRect(
                clipper: _RevealClipper(t),
                child: CustomPaint(
                  painter: _trend
                      ? _DayBarsPainter(masuk, keluar, AppTheme.income,
                          AppTheme.expense)
                      : _LinePainter(daily, primary),
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            for (final i in ticks)
              Text(short.format(at(i)),
                  style: TextStyle(fontSize: 10, color: AppTheme.muted)),
          ]),
          const Divider(height: 24),
          Row(children: [
            Expanded(
                flex: 2,
                child: Text('Tanggal',
                    style: TextStyle(fontSize: 12, color: AppTheme.muted))),
            Expanded(
                flex: 4,
                child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text('Keluar & Masuk',
                        style: TextStyle(fontSize: 12, color: AppTheme.muted)))),
            Expanded(
                flex: 3,
                child: Text('Saldo',
                    textAlign: TextAlign.end,
                    style: TextStyle(fontSize: 12, color: AppTheme.muted))),
          ]),
          if (days.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Center(
                  child: Text('Belum ada transaksi di periode ini.',
                      style: TextStyle(color: AppTheme.muted))),
            ),
          for (final day in days) ...[
            const Divider(height: 14),
            Row(children: [
              Expanded(flex: 2, child: Text(short.format(day))),
              Expanded(
                flex: 4,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  if (keluar[day.difference(start).inDays] > 0)
                    FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(_money(keluar[day.difference(start).inDays]),
                            style: TextStyle(
                                fontSize: 13, color: AppTheme.expense))),
                  if (masuk[day.difference(start).inDays] > 0)
                    FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(_money(masuk[day.difference(start).inDays]),
                            style: TextStyle(
                                fontSize: 13, color: AppTheme.income))),
                ]),
              ),
              Expanded(
                flex: 3,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(_money(daily[day.difference(start).inDays]),
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                ),
              ),
            ]),
          ],
        ]),
      ),
    );
  }
}

/// Membuka grafik dari kiri ke kanan.
class _RevealClipper extends CustomClipper<Rect> {
  const _RevealClipper(this.t);
  final double t;
  @override
  Rect getClip(Size size) => Rect.fromLTWH(0, 0, size.width * t, size.height);
  @override
  bool shouldReclip(_RevealClipper old) => old.t != t;
}

/// Batang masuk (hijau) dan keluar (merah) per hari.
class _DayBarsPainter extends CustomPainter {
  const _DayBarsPainter(this.masuk, this.keluar, this.inColor, this.outColor);
  final List<int> masuk;
  final List<int> keluar;
  final Color inColor;
  final Color outColor;

  @override
  void paint(Canvas canvas, Size size) {
    final top = [...masuk, ...keluar].fold<int>(0, math.max);
    if (top == 0) return;
    final step = size.width / masuk.length;
    final w = math.max(1.5, step * 0.32);
    void bar(int i, int v, double dx, Color c) {
      if (v == 0) return;
      final h = (size.height - 4) * v / top;
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(step * i + dx, size.height - h, w, h),
              const Radius.circular(2)),
          Paint()..color = c);
    }

    for (var i = 0; i < masuk.length; i++) {
      bar(i, masuk[i], step * 0.1, inColor);
      bar(i, keluar[i], step * 0.1 + w, outColor);
    }
  }

  @override
  bool shouldRepaint(_DayBarsPainter old) =>
      !listEquals(old.masuk, masuk) || !listEquals(old.keluar, keluar);
}
