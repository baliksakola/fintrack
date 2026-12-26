part of 'dashboard_screen.dart';

/// Pipo, sugar glider penabung: maskot FinTrack yang digambar sendiri.
class _Pipo extends StatelessWidget {
  const _Pipo({required this.size, this.worried = false});
  final double size;
  final bool worried;

  @override
  Widget build(BuildContext context) => Semantics(
        label: worried ? 'Pipo cemas' : 'Pipo senang',
        image: true,
        child: CustomPaint(
            size: Size.square(size), painter: _PipoPainter(worried)),
      );
}

class _PipoPainter extends CustomPainter {
  const _PipoPainter(this.worried);
  final bool worried;

  static const _fur = Color(0xFFA9B4C8);
  static const _dark = Color(0xFF4A5270);
  static const _cream = Color(0xFFFFF6EA);
  static const _pink = Color(0xFFF4A9B8);
  static const _eye = Color(0xFF2B2F45);
  static const _mouth = Color(0xFFE0637C);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 200);
    Paint fill(Color color) => Paint()..color = color;
    Paint stroke(Color color, double width) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    void oval(double x, double y, double rx, double ry, Color color,
        [double degrees = 0]) {
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(degrees * math.pi / 180);
      canvas.drawOval(
          Rect.fromCenter(center: Offset.zero, width: rx * 2, height: ry * 2),
          fill(color));
      canvas.restore();
    }

    // Ekor tebal.
    canvas.drawPath(
        Path()
          ..moveTo(122, 165)
          ..cubicTo(185, 190, 205, 120, 168, 92)
          ..cubicTo(160, 118, 165, 150, 118, 146)
          ..close(),
        fill(_dark));
    // Selaput untuk melayang.
    final left = Path()
      ..moveTo(66, 118)
      ..cubicTo(34, 116, 16, 132, 14, 150)
      ..cubicTo(36, 146, 40, 164, 34, 176)
      ..cubicTo(52, 162, 70, 168, 80, 172)
      ..close();
    final right = Path()
      ..moveTo(134, 118)
      ..cubicTo(166, 116, 184, 132, 186, 150)
      ..cubicTo(164, 146, 160, 164, 166, 176)
      ..cubicTo(148, 162, 130, 168, 120, 172)
      ..close();
    for (final wing in [left, right]) {
      canvas.drawPath(wing, fill(_fur));
      canvas.drawPath(wing, stroke(_dark, 5));
    }
    oval(100, 142, 40, 40, _fur);
    oval(100, 150, 26, 29, _cream);
    oval(44, 44, 23, 27, _fur, -28);
    oval(46, 47, 12, 17, _pink, -28);
    oval(156, 44, 23, 27, _fur, 28);
    oval(154, 47, 12, 17, _pink, 28);
    canvas.drawPath(
        Path()
          ..moveTo(100, 30)
          ..cubicTo(152, 30, 172, 64, 170, 88)
          ..cubicTo(168, 116, 130, 132, 100, 132)
          ..cubicTo(70, 132, 32, 116, 30, 88)
          ..cubicTo(28, 64, 48, 30, 100, 30)
          ..close(),
        fill(_fur));
    canvas.drawPath(
        Path()
          ..moveTo(100, 92)
          ..cubicTo(128, 82, 150, 94, 148, 108)
          ..cubicTo(134, 128, 66, 128, 52, 108)
          ..cubicTo(50, 94, 72, 82, 100, 92)
          ..close(),
        fill(_cream));
    // Garis khas dari dahi ke hidung.
    canvas.drawPath(
        Path()
          ..moveTo(92, 31)
          ..cubicTo(98, 29, 102, 29, 108, 31)
          ..cubicTo(106, 52, 104, 66, 100, 76)
          ..cubicTo(96, 66, 94, 52, 92, 31)
          ..close(),
        fill(_dark));
    for (final x in const [70.0, 130.0]) {
      oval(x, 86, 13, 15, _eye);
      oval(x + 4, 80, 5, 5, Colors.white);
      oval(x - 4, 92, 2.5, 2.5, Colors.white);
    }
    oval(100, 101, 7, 5, _mouth);
    if (worried) {
      canvas.drawLine(
          const Offset(62, 66), const Offset(80, 61), stroke(_dark, 4));
      canvas.drawLine(
          const Offset(138, 66), const Offset(120, 61), stroke(_dark, 4));
      canvas.drawPath(
          Path()
            ..moveTo(92, 114)
            ..quadraticBezierTo(100, 107, 108, 114),
          stroke(_eye, 3.5));
    } else {
      canvas.drawPath(
          Path()
            ..moveTo(91, 108)
            ..quadraticBezierTo(100, 122, 109, 108)
            ..close(),
          fill(_mouth));
    }
    oval(50, 106, 9, 6, _pink.withValues(alpha: 0.75));
    oval(150, 106, 9, 6, _pink.withValues(alpha: 0.75));
    oval(82, 141, 9, 7, _fur);
    oval(118, 141, 9, 7, _fur);
    // Koin tabungan.
    oval(100, 146, 15, 15, const Color(0xFFD99A1E));
    oval(100, 146, 12, 12, const Color(0xFFF6C453));
    oval(100, 146, 4, 7, const Color(0xFFD99A1E));
    oval(82, 180, 13, 7, _pink);
    oval(118, 180, 13, 7, _pink);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PipoPainter old) => old.worried != worried;
}

/// Gelembung ucapan Pipo.
class _PipoSays extends StatelessWidget {
  const _PipoSays(this.message);
  final String message;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Text(message,
            style: const TextStyle(
                fontSize: 12, height: 1.4, color: AppTheme.ink)),
      );
}

/// Komentar Pipo untuk pemasukan dan pengeluaran bulan ini.
(String, bool) _pipoMood(int income, int expense) {
  if (income == 0 && expense == 0) {
    return ('Halo, aku Pipo! Ketuk + untuk catatan pertamamu.', false);
  }
  if (expense > income) {
    return ('Hati-hati, bulan ini uang keluar lebih besar dari yang masuk.', true);
  }
  final percent = (income - expense) * 100 ~/ income;
  if (percent == 0) return ('Pas-pasan bulan ini. Yuk sisihkan sedikit.', false);
  return ('Hebat! Bulan ini kamu sudah menyisihkan $percent% 🌰', false);
}

/// Bagian atas beranda: Pipo dan ucapannya.
class _PipoHero extends StatelessWidget {
  const _PipoHero({required this.database});
  final AppDatabase database;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return _ActiveTransactions(
      database: database,
      builder: (context, list) {
        final (income, expense) = _monthTotals(list, DateTime.now());
        final (message, worried) = _pipoMood(income, expense);
        return Container(
          padding: const EdgeInsets.fromLTRB(12, 0, 16, 16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [primary, Color.lerp(primary, Colors.white, 0.3)!]),
            borderRadius:
                const BorderRadius.vertical(bottom: Radius.circular(32)),
          ),
          child: Row(children: [
            _Pipo(size: 116, worried: worried),
            const SizedBox(width: 8),
            Expanded(child: _PipoSays(message)),
          ]),
        );
      },
    );
  }
}

/// Pemasukan dan pengeluaran pada bulan [month].
(int, int) _monthTotals(List<FinanceTransaction> list, DateTime month) {
  var income = 0;
  var expense = 0;
  for (final tx in list) {
    if (tx.occurredAt.year != month.year ||
        tx.occurredAt.month != month.month) {
      continue;
    }
    if (tx.type == 'income') income += tx.amount;
    if (tx.type == 'expense') expense += tx.amount;
  }
  return (income, expense);
}
