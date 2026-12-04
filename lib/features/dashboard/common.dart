part of 'dashboard_screen.dart';

DateTime _addMonthsClamped(DateTime date, int months) {
  final target = DateTime(date.year, date.month + months, 1);
  final lastDay = DateTime(target.year, target.month + 1, 0).day;
  return DateTime(target.year, target.month, date.day > lastDay ? lastDay : date.day);
}

class _OverviewMetric extends StatelessWidget {
  const _OverviewMetric({required this.title, required this.value, required this.color, this.hideable = false});
  final bool hideable;
  final String title; final int value; final Color color;
  @override
  Widget build(BuildContext context) => Card(child: Padding(
    padding: const EdgeInsets.all(14),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: Theme.of(context).textTheme.bodySmall),
      const SizedBox(height: 5),
      Text(hideable ? _money(value) : _rupiah.format(value), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.bold, color: color)),
    ]),
  ));
}

class _OverviewLine extends StatelessWidget {
  const _OverviewLine({required this.label, required this.value, this.color, this.strong = false});
  final String label; final String value; final Color? color; final bool strong;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(children: [
      Expanded(child: Text(label, style: TextStyle(fontWeight: strong ? FontWeight.bold : null))),
      const SizedBox(width: 8),
      Text(value, textAlign: TextAlign.end, style: TextStyle(fontWeight: strong ? FontWeight.bold : null, color: color)),
    ]),
  );
}

/// Ikon menu dalam kotak membulat, dipakai di seluruh daftar.
class _MenuIcon extends StatelessWidget {
  const _MenuIcon(this.icon, {this.color});
  final IconData icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final accent = color ?? Theme.of(context).colorScheme.primary;
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Icon(icon, size: 22, color: accent),
    );
  }
}

void _openReports(BuildContext context, AppDatabase database) {
  Navigator.of(context).push(MaterialPageRoute(
    builder: (_) => Scaffold(
      appBar: AppBar(title: const Text('Laporan keuangan')),
      body: _ReportsPage(database: database),
    ),
  ));
}
