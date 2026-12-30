import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Layar PIN dengan tombol angka. Saat [setup], PIN diminta dua kali.
class PinLockView extends StatefulWidget {
  const PinLockView({
    super.key,
    required this.setup,
    required this.busy,
    required this.onSubmit,
    this.error,
    this.onBiometric,
  });

  final bool setup;
  final bool busy;
  final String? error;
  final Future<void> Function(String pin, String confirm) onSubmit;
  final VoidCallback? onBiometric;

  @override
  State<PinLockView> createState() => _PinLockViewState();
}

class _PinLockViewState extends State<PinLockView> {
  String _entry = '';
  String? _first;

  Future<void> _press(String digit) async {
    if (widget.busy || _entry.length >= 6) return;
    setState(() => _entry += digit);
    if (_entry.length < 6) return;
    final entry = _entry;
    if (widget.setup && _first == null) {
      setState(() {
        _first = entry;
        _entry = '';
      });
      return;
    }
    await widget.onSubmit(_first ?? entry, entry);
    if (mounted) {
      setState(() {
        _entry = '';
        _first = null;
      });
    }
  }

  void _erase() {
    if (widget.busy || _entry.isEmpty) return;
    setState(() => _entry = _entry.substring(0, _entry.length - 1));
  }

  Widget _key({required Widget child, VoidCallback? onTap, bool filled = true}) =>
      Padding(
        padding: const EdgeInsets.all(6),
        child: Material(
          color: filled ? AppTheme.surface : Colors.transparent,
          elevation: filled ? 1 : 0,
          shadowColor: Colors.black26,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(width: 68, height: 68, child: Center(child: child)),
          ),
        ),
      );

  Widget _digit(String value) => _key(
        onTap: () => _press(value),
        child: Text(value,
            style: TextStyle(
                color: AppTheme.ink, fontSize: 25, fontWeight: FontWeight.w700)),
      );

  @override
  Widget build(BuildContext context) {
    final prompt = !widget.setup
        ? 'Masukkan PIN 6 angka'
        : _first == null
            ? 'Buat PIN keamanan 6 angka'
            : 'Ulangi PIN';
    final primary = Theme.of(context).colorScheme.primary;
    return Scaffold(
      backgroundColor: AppTheme.header,
      body: Column(children: [
        SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 26),
            child: Column(children: [
              Container(
                width: 64,
                height: 64,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.22),
                    shape: BoxShape.circle),
                child: const Icon(Icons.account_balance_wallet_rounded,
                    color: Colors.white, size: 32),
              ),
              const SizedBox(height: 12),
              const Text('FinTrack Paday',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(prompt, style: const TextStyle(color: Colors.white70)),
            ]),
          ),
        ),
        Expanded(
          child: Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppTheme.background,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(32)),
            ),
            child: SafeArea(
              top: false,
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(children: [
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      for (var i = 0; i < 6; i++)
                        AnimatedContainer(
                          key: Key('pin-dot-$i'),
                          duration: const Duration(milliseconds: 160),
                          curve: Curves.easeOut,
                          width: 14,
                          height: 14,
                          margin: const EdgeInsets.symmetric(horizontal: 7),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: i < _entry.length
                                ? primary
                                : Colors.transparent,
                            border: Border.all(color: primary, width: 2),
                          ),
                        ),
                    ]),
                    SizedBox(
                      height: 48,
                      child: Center(
                        child: widget.busy
                            ? SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                    color: primary, strokeWidth: 3))
                            : Text(widget.error ?? '',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                    color: AppTheme.expense,
                                    fontWeight: FontWeight.w700)),
                      ),
                    ),
                    for (final row in const [
                      ['1', '2', '3'],
                      ['4', '5', '6'],
                      ['7', '8', '9'],
                    ])
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [for (final value in row) _digit(value)],
                      ),
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      widget.onBiometric == null
                          ? const SizedBox(width: 80, height: 80)
                          : _key(
                              filled: false,
                              onTap: widget.onBiometric,
                              child: Icon(Icons.fingerprint,
                                  color: primary,
                                  size: 38,
                                  semanticLabel: 'Gunakan biometrik'),
                            ),
                      _digit('0'),
                      _key(
                        filled: false,
                        onTap: _erase,
                        child: Icon(Icons.backspace_outlined,
                            color: AppTheme.muted, semanticLabel: 'Hapus angka'),
                      ),
                    ]),
                  ]),
                ),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}
