import 'package:material_ui/material_ui.dart';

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
        padding: const EdgeInsets.all(7),
        child: Material(
          color: filled ? const Color(0x22FFFFFF) : Colors.transparent,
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
            style: const TextStyle(
                color: Colors.white, fontSize: 25, fontWeight: FontWeight.w700)),
      );

  @override
  Widget build(BuildContext context) {
    final prompt = !widget.setup
        ? 'Masukkan PIN 6 angka'
        : _first == null
            ? 'Buat PIN keamanan 6 angka'
            : 'Ulangi PIN';
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF312E81), Color(0xFF4F46E5), Color(0xFF111827)],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(children: [
                Container(
                  width: 72,
                  height: 72,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(22)),
                  child: const Icon(Icons.account_balance_wallet_rounded,
                      color: Color(0xFF4F46E5), size: 38),
                ),
                const SizedBox(height: 16),
                const Text('FinTrack Paday',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                Text(prompt, style: const TextStyle(color: Colors.white70)),
                const SizedBox(height: 22),
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  for (var i = 0; i < 6; i++)
                    Container(
                      key: Key('pin-dot-$i'),
                      width: 14,
                      height: 14,
                      margin: const EdgeInsets.symmetric(horizontal: 7),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: i < _entry.length
                            ? Colors.white
                            : Colors.transparent,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                    ),
                ]),
                SizedBox(
                  height: 52,
                  child: Center(
                    child: widget.busy
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child:
                                CircularProgressIndicator(color: Colors.white))
                        : Text(widget.error ?? '',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                color: Color(0xFFFFE4E6),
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
                      ? const SizedBox(width: 82)
                      : _key(
                          filled: false,
                          onTap: widget.onBiometric,
                          child: const Icon(Icons.fingerprint,
                              color: Colors.white,
                              size: 38,
                              semanticLabel: 'Gunakan biometrik'),
                        ),
                  _digit('0'),
                  _key(
                    filled: false,
                    onTap: _erase,
                    child: const Icon(Icons.backspace_outlined,
                        color: Colors.white, semanticLabel: 'Hapus angka'),
                  ),
                ]),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
