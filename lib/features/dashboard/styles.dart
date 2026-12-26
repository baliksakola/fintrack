part of 'dashboard_screen.dart';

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
