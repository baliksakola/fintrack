part of 'dashboard_screen.dart';

/// Menu bawah dengan tombol catat di tengah.
class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.selected, required this.onSelect, required this.onCatat});
  final int selected;
  final ValueChanged<int> onSelect;
  final VoidCallback onCatat;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    Widget item(int index, IconData icon, String label) {
      final color = selected == index ? primary : AppTheme.muted;
      return Expanded(
        child: Semantics(
          button: true,
          selected: selected == index,
          child: InkWell(
            onTap: () => onSelect(index),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 9),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Icon(icon, color: color, size: 23),
                const SizedBox(height: 2),
                Text(label, maxLines: 1, style: TextStyle(fontSize: 11, color: color,
                    fontWeight: selected == index ? FontWeight.w700 : FontWeight.w500)),
              ]),
            ),
          ),
        ),
      );
    }
    return Material(
      color: Colors.white,
      child: SafeArea(
        top: false,
        child: DecoratedBox(
          decoration: const BoxDecoration(border: Border(top: BorderSide(color: AppTheme.line))),
          child: Row(children: [
            item(0, Icons.home_outlined, 'Beranda'),
            item(1, Icons.receipt_long_outlined, 'Aktivitas'),
            Expanded(
              child: Center(
                heightFactor: 1,
                child: IconButton.filled(
                  tooltip: 'Catat',
                  onPressed: onCatat,
                  style: IconButton.styleFrom(minimumSize: const Size(52, 52)),
                  icon: const Icon(Icons.add_rounded, size: 28),
                ),
              ),
            ),
            item(2, Icons.event_note_outlined, 'Rencana'),
            item(4, Icons.more_horiz_rounded, 'Lainnya'),
          ]),
        ),
      ),
    );
  }
}

/// Delapan menu utama pada beranda tema Profesional.
class _MenuGrid extends StatelessWidget {
  const _MenuGrid({required this.items});
  final List<(IconData, String, VoidCallback)> items;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return LayoutBuilder(
      builder: (context, box) => Wrap(children: [
        for (final (icon, label, onTap) in items)
          SizedBox(
            width: box.maxWidth / 4,
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 7),
                child: Column(children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(icon, color: primary),
                  ),
                  const SizedBox(height: 6),
                  FittedBox(fit: BoxFit.scaleDown,
                      child: Text(label, style: const TextStyle(fontSize: 12))),
                ]),
              ),
            ),
          ),
      ]),
    );
  }
}

/// Sisa anggaran dan kemajuan tabungan untuk tema Kartu ringkas.
class _SummaryTiles extends StatelessWidget {
  const _SummaryTiles({required this.database});
  final AppDatabase database;

  @override
  Widget build(BuildContext context) => StreamBuilder<List<Budget>>(
    stream: database.watchBudgetsForMonth(DateTime.now()),
    builder: (context, budgets) => StreamBuilder<List<FinanceTransaction>>(
      stream: database.watchTransactions(),
      builder: (context, transactions) => StreamBuilder<List<FinancialGoal>>(
        stream: database.watchFinancialGoals(),
        builder: (context, goals) {
          final spent = expenseByCategory(
              transactions.data ?? const <FinanceTransaction>[], DateTime.now());
          var limit = 0;
          var used = 0;
          for (final b in budgets.data ?? const <Budget>[]) {
            limit += b.monthlyLimit;
            used += spent[b.category] ?? 0;
          }
          var target = 0;
          var saved = 0;
          for (final goal in goals.data ?? const <FinancialGoal>[]) {
            target += goal.targetAmount;
            saved += goal.savedAmount;
          }
          Widget tile(String label, String value, double ratio) => Expanded(
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(label, style: const TextStyle(fontSize: 12, color: AppTheme.muted)),
                  FittedBox(fit: BoxFit.scaleDown,
                      child: Text(value, style: AppTheme.display(20))),
                  const SizedBox(height: 8),
                  _AnimatedBar(value: ratio, minHeight: 6,
                      borderRadius: BorderRadius.circular(3)),
                ]),
              ),
            ),
          );
          return Row(children: [
            tile('Sisa anggaran', limit == 0 ? 'Belum diatur' : _money(limit - used),
                limit == 0 ? 0 : used / limit),
            const SizedBox(width: 10),
            tile('Tabungan', target == 0 ? 'Belum diatur' : '${(saved * 100 / target).round()}%',
                target == 0 ? 0 : saved / target),
          ]);
        },
      ),
    ),
  );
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
