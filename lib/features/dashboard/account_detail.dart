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

/// Detail satu rekening: ringkasan bulan, analisis saldo, dan mutasi.
class _AccountDetailPage extends StatefulWidget {
  const _AccountDetailPage({required this.database, required this.account});
  final AppDatabase database;
  final Account account;

  @override
  State<_AccountDetailPage> createState() => _AccountDetailPageState();
}

class _AccountDetailPageState extends State<_AccountDetailPage> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  bool _analysis = false;
  bool _trend = false;
  final _collapsed = <int>{};

  void _shift(int step) => setState(() {
        _month = DateTime(_month.year, _month.month + step);
        _collapsed.clear();
      });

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
    final inMonth = [
      for (final m in moves)
        if (m.at.year == _month.year && m.at.month == _month.month) m
    ];
    var income = 0;
    var expense = 0;
    for (final m in inMonth) {
      if (m.delta >= 0) {
        income += m.delta;
      } else {
        expense += -m.delta;
      }
    }
    final total = income + expense;
    final byDay = <int, List<AccountMove<FinanceTransaction>>>{};
    for (final m in inMonth) {
      byDay.putIfAbsent(m.at.day, () => []).add(m);
    }
    final days = byDay.keys.toList()..sort((a, b) => b.compareTo(a));
    final daily = dailyBalances(
        balance, [for (final m in moves) (m.at, m.delta)], _month);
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
              _EmojiBubble(_accountEmojis[account.type] ?? '👛'),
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
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(DateFormat('MM/yyyy').format(_month),
                      style: AppTheme.display(16)),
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
          segment('Analisis', _analysis, () => setState(() => _analysis = true)),
          segment('Detail', !_analysis, () => setState(() => _analysis = false)),
        ]),
      ),
    );

    return _MonthSwipe(
      month: _month,
      onShift: _shift,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        children: [
          _FadeIn(child: header),
          const SizedBox(height: 14),
          toggle,
          const SizedBox(height: 14),
          AnimatedSize(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: _analysis
                ? _analysisView(context, daily, byDay, days)
                : _detailView(context, byDay, days),
          ),
        ],
      ),
    );
  }

  Widget _detailView(BuildContext context,
      Map<int, List<AccountMove<FinanceTransaction>>> byDay, List<int> days) {
    if (days.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(28),
        child: Text('Belum ada transaksi di bulan ini.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppTheme.muted)),
      );
    }
    return Column(children: [
      for (final day in days)
        _dayCard(context, day, byDay[day]!),
    ]);
  }

  Widget _dayCard(BuildContext context, int day,
      List<AccountMove<FinanceTransaction>> items) {
    final date = DateTime(_month.year, _month.month, day);
    final open = !_collapsed.contains(day);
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
      margin: const EdgeInsets.only(bottom: 10),
      clipBehavior: Clip.antiAlias,
      child: Column(children: [
        InkWell(
          onTap: () => setState(
              () => open ? _collapsed.add(day) : _collapsed.remove(day)),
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
    final sub = tx.type == 'transfer' ? 'Transfer' : (tx.category ?? '');
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(children: [
        _EmojiBubble(emoji),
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

  Widget _analysisView(BuildContext context, List<int> daily,
      Map<int, List<AccountMove<FinanceTransaction>>> byDay, List<int> days) {
    final primary = Theme.of(context).colorScheme.primary;
    final last = daily.length;
    final masuk = List<int>.filled(last, 0);
    final keluar = List<int>.filled(last, 0);
    for (final e in byDay.entries) {
      for (final m in e.value) {
        if (m.delta >= 0) {
          masuk[e.key - 1] += m.delta;
        } else {
          keluar[e.key - 1] += -m.delta;
        }
      }
    }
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
    final month = _month.month;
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
              key: ValueKey('$_trend-$_month'),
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
            for (final d in [1, 8, 15, 22, last])
              Text('$d/$month',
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
                  child: Text('Belum ada transaksi di bulan ini.',
                      style: TextStyle(color: AppTheme.muted))),
            ),
          for (final day in days) ...[
            const Divider(height: 14),
            Row(children: [
              Expanded(flex: 2, child: Text('$day/$month')),
              Expanded(
                flex: 4,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  if (keluar[day - 1] > 0)
                    FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(_money(keluar[day - 1]),
                            style: TextStyle(
                                fontSize: 13, color: AppTheme.expense))),
                  if (masuk[day - 1] > 0)
                    FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(_money(masuk[day - 1]),
                            style: TextStyle(
                                fontSize: 13, color: AppTheme.income))),
                ]),
              ),
              Expanded(
                flex: 3,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(_money(daily[day - 1]),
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
