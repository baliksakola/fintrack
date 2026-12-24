part of 'dashboard_screen.dart';

// Komponen dunia balok. Semua animasi berhenti sendiri agar hemat baterai,
// dan dilewati bila pengguna mematikan animasi di HP.
Duration _blockMotion(BuildContext context, int ms) =>
    MediaQuery.maybeOf(context)?.disableAnimations ?? false
        ? Duration.zero
        : Duration(milliseconds: ms);

/// Panel tebal dengan bayangan padat di bawahnya.
class _Block extends StatelessWidget {
  const _Block({
    required this.child,
    this.color = Colors.white,
    this.padding = const EdgeInsets.all(14),
  });
  final EdgeInsets padding;
  final Widget child;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: padding,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(12),
      boxShadow: const [BoxShadow(color: Colors.black26, offset: Offset(0, 5))],
    ),
    child: child,
  );
}

/// Muncul dengan pantulan kecil.
class _Pop extends StatelessWidget {
  const _Pop({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0.85, end: 1),
    duration: _blockMotion(context, 450),
    curve: Curves.easeOutBack,
    child: child,
    builder: (context, scale, child) => Transform.scale(scale: scale, child: child),
  );
}

/// Karakter balok yang melompat sambil melambai; ketuk untuk mengulang.
class _BlockHero extends StatefulWidget {
  const _BlockHero();

  @override
  State<_BlockHero> createState() => _BlockHeroState();
}

class _BlockHeroState extends State<_BlockHero> {
  int _jumps = 0;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Karakter balok, ketuk untuk melompat',
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() => _jumps++),
      child: TweenAnimationBuilder<double>(
        key: ValueKey(_jumps),
        tween: Tween(begin: 0, end: 1),
        duration: _blockMotion(context, 1200),
        builder: (context, t, _) => SizedBox(
          height: 72,
          width: 56,
          child: CustomPaint(painter: _HeroPainter(t)),
        ),
      ),
    ),
  );
}

class _HeroPainter extends CustomPainter {
  const _HeroPainter(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final jump = math.sin(math.min(t * 2, 1) * math.pi) * 14;
    final wave = math.sin(t * math.pi * 4) * 0.5;
    canvas.scale(0.62);
    final x = size.width / 0.62 / 2 - 28;
    final y = 16.0 - jump;

    void block(double left, double top, double w, double h, Color color) {
      final rect = Rect.fromLTWH(x + left, y + top, w, h);
      canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(4)),
          Paint()..color = color);
      canvas.drawRect(Rect.fromLTWH(rect.left, rect.bottom - 4, w, 4),
          Paint()..color = const Color(0x33000000));
    }

    const skin = Color(0xFFF2C39B);
    const pants = Color(0xFF1F3A8A);
    block(16, 0, 24, 8, const Color(0xFF7A3E12));
    block(16, 6, 24, 24, skin);
    block(21, 15, 4, 5, AppTheme.ink);
    block(31, 15, 4, 5, AppTheme.ink);
    block(13, 31, 30, 36, AppTheme.xp);
    block(44, 31, 11, 32, skin);
    canvas.save();
    canvas.translate(x + 12, y + 35);
    canvas.rotate(0.6 + wave);
    canvas.drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(-6, -3, 11, 32), const Radius.circular(4)),
        Paint()..color = skin);
    canvas.restore();
    block(13, 68, 14, 30, pants);
    block(29, 68, 14, 30, pants);
  }

  @override
  bool shouldRepaint(_HeroPainter old) => old.t != t;
}

/// Jalur rumput bertonjol di atas menu bawah.
class _Grass extends StatelessWidget {
  const _Grass();

  @override
  Widget build(BuildContext context) => const SizedBox(
    height: 14,
    width: double.infinity,
    child: CustomPaint(painter: _GrassPainter()),
  );
}

class _GrassPainter extends CustomPainter {
  const _GrassPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = AppTheme.grass);
    final stud = Paint()..color = const Color(0xFF6FE077);
    for (var x = 12.0; x < size.width; x += 24) {
      canvas.drawCircle(Offset(x, 7), 4.5, stud);
    }
  }

  @override
  bool shouldRepaint(_GrassPainter old) => false;
}
