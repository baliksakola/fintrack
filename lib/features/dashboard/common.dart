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
        shape: BoxShape.circle,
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

Duration _motion(BuildContext context, [int ms = 350]) =>
    MediaQuery.disableAnimationsOf(context) ? Duration.zero : Duration(milliseconds: ms);

/// Memudarkan dan menggeser halaman sedikit saat pindah tab, tanpa
/// membangun ulang atau menghapus status halaman di dalamnya.
class _PageFade extends StatefulWidget {
  const _PageFade({required this.index, required this.child});
  final int index;
  final Widget child;

  @override
  State<_PageFade> createState() => _PageFadeState();
}

class _PageFadeState extends State<_PageFade> with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 260), value: 1);
  late final Animation<double> _curve =
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic);

  @override
  void didUpdateWidget(_PageFade old) {
    super.didUpdateWidget(old);
    if (old.index != widget.index && !MediaQuery.disableAnimationsOf(context)) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
        opacity: _curve,
        child: SlideTransition(
          position: Tween(begin: const Offset(0, 0.02), end: Offset.zero).animate(_curve),
          child: widget.child,
        ),
      );
}

/// Nominal yang berhitung naik/turun saat nilainya berubah. Tidak beranimasi
/// saat pertama tampil, saat saldo disembunyikan, atau saat animasi dimatikan.
class _AnimatedMoney extends StatelessWidget {
  const _AnimatedMoney(this.value, {this.style, this.animate = true});
  final int value;
  final TextStyle? style;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    if (!animate || AppPreferences.hideBalance.value) {
      return Text(_money(value), style: style);
    }
    return TweenAnimationBuilder<double>(
      tween: Tween(end: value.toDouble()),
      duration: _motion(context, 600),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => Text(_money(v.round()), style: style),
    );
  }
}

/// Batang kemajuan yang tumbuh dari kosong dan bergerak halus saat berubah.
class _AnimatedBar extends StatelessWidget {
  const _AnimatedBar({
    required this.value,
    this.minHeight,
    this.color,
    this.backgroundColor,
    this.borderRadius,
  });
  final double value;
  final double? minHeight;
  final Color? color;
  final Color? backgroundColor;
  final BorderRadiusGeometry? borderRadius;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: value.isFinite ? value.clamp(0.0, 1.0).toDouble() : 0.0),
        duration: _motion(context, 500),
        curve: Curves.easeOutCubic,
        builder: (context, v, _) => LinearProgressIndicator(
          value: v,
          minHeight: minHeight,
          color: color,
          backgroundColor: backgroundColor,
          borderRadius: borderRadius,
        ),
      );
}
