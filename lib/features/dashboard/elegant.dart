part of 'dashboard_screen.dart';

/// Menu bawah berbentuk pil: Ringkasan, Catat, Arsip.
class _PillBar extends StatelessWidget {
  const _PillBar({
    required this.selected,
    required this.onHome,
    required this.onCatat,
    required this.onArchive,
  });
  final int selected;
  final VoidCallback onHome;
  final VoidCallback onCatat;
  final VoidCallback onArchive;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    Widget item(String label, bool active, VoidCallback onTap) => Expanded(
          child: Semantics(
            selected: active,
            child: TextButton(
              onPressed: onTap,
              style: TextButton.styleFrom(
                  foregroundColor: active ? primary : AppTheme.muted),
              child: Text(label,
                  maxLines: 1,
                  style: TextStyle(fontWeight: active ? FontWeight.w800 : FontWeight.w500)),
            ),
          ),
        );
    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 4, 16, 10),
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(40),
          border: Border.all(color: AppTheme.line),
        ),
        child: Row(children: [
          item('Ringkasan', selected == 0, onHome),
          Expanded(
            child: FilledButton(
              onPressed: onCatat,
              style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.gold, foregroundColor: Colors.white),
              child: const Text('+ Catat', maxLines: 1),
            ),
          ),
          item('Arsip', selected != 0, onArchive),
        ]),
      ),
    );
  }
}

/// Saldo pada akhir tiap hari selama [days] hari terakhir, dihitung mundur dari
/// saldo sekarang. Transfer tidak mengubah total sehingga diabaikan.
List<int> _balanceHistory(
    int current, List<FinanceTransaction> transactions, int days, DateTime now) {
  final net = List<int>.filled(days, 0);
  final today = DateTime.utc(now.year, now.month, now.day);
  for (final tx in transactions) {
    final at = tx.occurredAt;
    final age = today.difference(DateTime.utc(at.year, at.month, at.day)).inDays;
    if (age < 0 || age >= days) continue;
    if (tx.type == 'income') net[age] += tx.amount;
    if (tx.type == 'expense') net[age] -= tx.amount;
  }
  final result = List<int>.filled(days, current);
  for (var age = 1; age < days; age++) {
    result[days - 1 - age] = result[days - age] - net[age - 1];
  }
  return result;
}

/// Grafik garis saldo dengan pilihan 1 bulan, 3 bulan, atau 1 tahun.
class _BalanceTrend extends StatefulWidget {
  const _BalanceTrend({required this.database});
  final AppDatabase database;

  @override
  State<_BalanceTrend> createState() => _BalanceTrendState();
}

class _BalanceTrendState extends State<_BalanceTrend> {
  static const _ranges = [('1 B', 30), ('3 B', 90), ('1 Th', 365)];
  int _days = 30;

  @override
  Widget build(BuildContext context) => StreamBuilder<int>(
        stream: widget.database.watchTotalBalance(),
        builder: (context, total) => StreamBuilder<List<FinanceTransaction>>(
          stream: widget.database.watchTransactions(),
          builder: (context, transactions) => StreamBuilder<List<Account>>(
            stream: widget.database.watchAccounts(),
            builder: (context, accounts) {
              final active = {for (final a in accounts.data ?? <Account>[]) a.id};
              final values = _balanceHistory(
                  total.data ?? 0,
                  [
                    for (final tx in transactions.data ?? <FinanceTransaction>[])
                      if (active.contains(tx.accountId)) tx,
                  ],
                  _days,
                  DateTime.now());
              return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SizedBox(
                  height: 76,
                  width: double.infinity,
                  child: TweenAnimationBuilder<double>(
                    key: ValueKey(_days),
                    tween: Tween(begin: 0, end: 1),
                    duration: _motion(context, 900),
                    curve: Curves.easeOutCubic,
                    builder: (context, t, _) => CustomPaint(
                        painter: _TrendPainter(
                            values, Theme.of(context).colorScheme.primary, t)),
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(spacing: 8, children: [
                  for (final (label, days) in _ranges)
                    ChoiceChip(
                      showCheckmark: false,
                      visualDensity: VisualDensity.compact,
                      label: Text(label),
                      selected: _days == days,
                      onSelected: (_) => setState(() => _days = days),
                    ),
                ]),
              ]);
            },
          ),
        ),
      );
}

class _TrendPainter extends CustomPainter {
  const _TrendPainter(this.values, this.color, this.progress);
  final List<int> values;
  final Color color;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final low = values.reduce(math.min);
    final span = math.max(1, values.reduce(math.max) - low);
    final flat = values.every((v) => v == low);
    Offset point(int i) => Offset(
        (size.width - 5) * i / (values.length - 1),
        flat ? size.height / 2 : size.height - 6 - (size.height - 12) * (values[i] - low) / span);
    final path = Path()..moveTo(point(0).dx, point(0).dy);
    for (var i = 1; i < values.length; i++) {
      path.lineTo(point(i).dx, point(i).dy);
    }
    canvas.clipRect(Rect.fromLTWH(0, 0, size.width * progress, size.height));
    final fill = Path.from(path)
      ..lineTo(size.width - 5, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
        fill,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [color.withValues(alpha: 0.25), color.withValues(alpha: 0)],
          ).createShader(Offset.zero & size));
    canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeJoin = StrokeJoin.round);
    canvas.drawCircle(point(values.length - 1), 4, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_TrendPainter old) =>
      old.progress != progress || old.color != color || !listEquals(old.values, values);
}

/// Tiga cincin anggaran bulan ini dengan sisa anggaran di tengah.
class _BudgetRings extends StatelessWidget {
  const _BudgetRings({required this.database});
  final AppDatabase database;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final colors = [
      Theme.of(context).colorScheme.primary,
      const Color(0xFF56708F),
      const Color(0xFFB4594A),
    ];
    return StreamBuilder<List<Budget>>(
      stream: database.watchBudgetsForMonth(now),
      builder: (context, budgets) => StreamBuilder<List<FinanceTransaction>>(
        stream: database.watchTransactions(),
        builder: (context, transactions) {
          final list = [...budgets.data ?? <Budget>[]]
            ..sort((a, b) => b.monthlyLimit.compareTo(a.monthlyLimit));
          if (list.isEmpty) return const SizedBox.shrink();
          final spent = expenseByCategory(transactions.data ?? <FinanceTransaction>[], now);
          final remaining = list.fold<int>(
              0, (sum, b) => sum + b.monthlyLimit - (spent[b.category] ?? 0));
          final top = list.take(3).toList();
          return Column(children: [
            SizedBox(
              width: 196,
              height: 196,
              child: Stack(alignment: Alignment.center, children: [
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: _motion(context, 900),
                  curve: Curves.easeOutCubic,
                  builder: (context, t, _) => CustomPaint(
                    size: const Size(196, 196),
                    painter: _RingsPainter([
                      for (final b in top)
                        b.monthlyLimit <= 0
                            ? 0.0
                            : ((spent[b.category] ?? 0) / b.monthlyLimit).clamp(0.0, 1.0) * t,
                    ], colors),
                  ),
                ),
                SizedBox(
                  width: 90,
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    FittedBox(child: Text(_money(remaining), style: AppTheme.display(24))),
                    const Text('sisa anggaran',
                        style: TextStyle(fontSize: 11, color: AppTheme.muted)),
                  ]),
                ),
              ]),
            ),
            const SizedBox(height: 8),
            Wrap(spacing: 14, alignment: WrapAlignment.center, children: [
              for (var i = 0; i < top.length; i++)
                Text('● ${top[i].category}',
                    style: TextStyle(fontSize: 12, color: colors[i])),
            ]),
            const SizedBox(height: 16),
          ]);
        },
      ),
    );
  }
}

class _RingsPainter extends CustomPainter {
  const _RingsPainter(this.ratios, this.colors);
  final List<double> ratios;
  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < ratios.length; i++) {
      final rect = (Offset.zero & size).deflate(6.0 + i * 17);
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9
        ..strokeCap = StrokeCap.round
        ..color = AppTheme.line;
      canvas.drawArc(rect, 0, math.pi * 2, false, paint);
      if (ratios[i] > 0) {
        canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * ratios[i], false, paint..color = colors[i]);
      }
    }
  }

  @override
  bool shouldRepaint(_RingsPainter old) => !listEquals(old.ratios, ratios);
}

/// Petak menu pada halaman Arsip.
class _Tile extends StatelessWidget {
  const _Tile(this.title, this.subtitle, this.onTap, {required this.height});
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final double height;

  @override
  Widget build(BuildContext context) => Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: BoxConstraints(minHeight: height, minWidth: double.infinity),
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(height: math.max(0, height - 84)),
                Text(title, style: AppTheme.display(24)),
                Text(subtitle, style: const TextStyle(fontSize: 12, color: AppTheme.muted)),
              ],
            ),
          ),
        ),
      );
}
