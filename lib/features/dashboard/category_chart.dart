part of 'dashboard_screen.dart';

const _chartColors = [
  Color(0xFF4F46E5), Color(0xFFDB2777), Color(0xFF0F766E),
  Color(0xFFC2410C), Color(0xFF1D4ED8), Color(0xFF15803D),
];

class _DonutPainter extends CustomPainter {
  _DonutPainter(this.values, this.colors, this.trackColor,
      [this.progress = 1]);
  final double progress;
  final List<int> values;
  final List<Color> colors;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final stroke = size.width * 0.18;
    final arc = rect.deflate(stroke / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = trackColor;
    canvas.drawArc(arc, 0, 6.283185307, false, paint);
    final total = values.fold<int>(0, (a, b) => a + b);
    if (total <= 0) return;
    var start = -1.5707963;
    for (var i = 0; i < values.length; i++) {
      final sweep = 6.283185307 * progress * values[i] / total;
      paint.color = colors[i % colors.length];
      // Celah tipis antar potongan agar lebih rapi.
      final gap = values.length > 1 && sweep > 0.08 ? 0.035 : 0.0;
      canvas.drawArc(arc, start + gap / 2, sweep - gap, false, paint);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) =>
      !listEquals(old.values, values) ||
      old.trackColor != trackColor ||
      old.progress != progress;
}

/// Pengeluaran per kategori untuk satu bulan, dibanding bulan sebelumnya.
class _CategoryBreakdownCard extends StatefulWidget {
  const _CategoryBreakdownCard({required this.database});
  final AppDatabase database;

  @override
  State<_CategoryBreakdownCard> createState() => _CategoryBreakdownCardState();
}

class _CategoryBreakdownCardState extends State<_CategoryBreakdownCard> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  void _shift(int step) =>
      setState(() => _month = DateTime(_month.year, _month.month + step));

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return StreamBuilder<List<FinanceTransaction>>(
      stream: widget.database.watchTransactions(),
      builder: (context, snapshot) {
        final all = snapshot.data ?? const <FinanceTransaction>[];
        final now = expenseByCategory(all, _month);
        final before =
            expenseByCategory(all, DateTime(_month.year, _month.month - 1));
        final total = now.values.fold<int>(0, (a, b) => a + b);
        final sorted = now.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));
        final shown = sorted.take(6).toList();
        final rest = sorted.skip(6).fold<int>(0, (a, e) => a + e.value);
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                  child: Text('Pengeluaran per kategori',
                      style: Theme.of(context).textTheme.titleMedium),
                ),
                IconButton(
                  tooltip: 'Bulan sebelumnya',
                  onPressed: () => _shift(-1),
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                Text(DateFormat('MMM yyyy', 'id_ID').format(_month),
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                IconButton(
                  tooltip: 'Bulan berikutnya',
                  onPressed: () => _shift(1),
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ]),
              if (total == 0)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Center(child: Text('Tidak ada data')),
                )
              else ...[
                const SizedBox(height: 8),
                Center(
                  child: SizedBox(
                    width: 150,
                    height: 150,
                    child: Stack(alignment: Alignment.center, children: [
                      CustomPaint(
                        size: const Size(150, 150),
                        painter: _DonutPainter(
                          [for (final e in shown) e.value, if (rest > 0) rest],
                          [..._chartColors, scheme.outline],
                          scheme.outlineVariant,
                        ),
                      ),
                      Column(mainAxisSize: MainAxisSize.min, children: [
                        const Text('Total', style: TextStyle(fontSize: 12)),
                        Text(_money(total),
                            style: const TextStyle(
                                fontWeight: FontWeight.w800, fontSize: 13)),
                      ]),
                    ]),
                  ),
                ),
                const SizedBox(height: 12),
                for (var i = 0; i < shown.length; i++)
                  _categoryRow(context, shown[i].key, shown[i].value, total,
                      before[shown[i].key] ?? 0, _chartColors[i]),
                if (rest > 0)
                  _categoryRow(context, 'Lainnya', rest, total, 0, scheme.outline,
                      showDelta: false),
              ],
            ]),
          ),
        );
      },
    );
  }

  Widget _categoryRow(BuildContext context, String name, int value, int total,
      int previous, Color color, {bool showDelta = true}) {
    final percent = value * 100 / total;
    String? delta;
    Color? deltaColor;
    if (showDelta) {
      if (previous == 0) {
        delta = 'baru';
      } else {
        final change = (value - previous) * 100 / previous;
        delta = '${change >= 0 ? '▲' : '▼'} ${change.abs().toStringAsFixed(0)}%';
        deltaColor = change > 0
            ? Theme.of(context).colorScheme.error
            : Theme.of(context).colorScheme.primary;
      }
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 8),
          Expanded(
              child: Text(name,
                  maxLines: 1, overflow: TextOverflow.ellipsis)),
          if (delta != null)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Text(delta,
                  style: TextStyle(fontSize: 11, color: deltaColor)),
            ),
          Text(_money(value),
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
        ]),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: percent / 100,
            minHeight: 6,
            color: color,
            backgroundColor: Theme.of(context).colorScheme.outlineVariant,
          ),
        ),
      ]),
    );
  }
}
