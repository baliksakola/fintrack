import '../theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';
import 'app_lock_service.dart';
import 'pin_lock_view.dart';
import '../../features/dashboard/dashboard_screen.dart';

/// Jeda sebelum PIN diminta lagi setelah aplikasi ditinggalkan.
const lockGrace = Duration(seconds: 30);

bool shouldLockAfter(DateTime leftAt, DateTime now) {
  final away = now.difference(leftAt);
  // Selisih negatif berarti jam HP diubah: kunci saja.
  return away.isNegative || away > lockGrace;
}

class AppLockGate extends StatefulWidget {
  const AppLockGate({super.key});

  @override
  State<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends State<AppLockGate> with WidgetsBindingObserver {
  bool _ready = false;
  bool _unlocked = false;
  bool _setup = false;
  bool _busy = false;
  String? _error;
  bool _biometric = false;
  DateTime? _leftAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initialize();
  }

  Future<void> _initialize() async {
    final hasPin = await AppLockService.instance.hasPin();
    final biometric =
        hasPin && await AppLockService.instance.biometricEnabled();
    if (!mounted) return;
    setState(() {
      _setup = !hasPin;
      _biometric = biometric;
      _ready = true;
    });
    if (biometric) {
      await _unlockBiometric();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      if (_unlocked) _leftAt ??= DateTime.now();
      return;
    }
    final leftAt = _leftAt;
    _leftAt = null;
    if (leftAt != null && mounted && shouldLockAfter(leftAt, DateTime.now())) {
      // Halaman dan dialog berada di atas gerbang ini, jadi ditutup dulu.
      Navigator.of(context).popUntil((route) => route.isFirst);
      setState(() => _unlocked = false);
      _initialize();
    }
  }

  Future<void> _submitPin(String pin, String confirm) async {
    if (_busy) return;
    setState(() { _busy = true; _error = null; });
    try {
      if (_setup) {
        if (pin != confirm) {
          setState(() => _error = 'PIN tidak sama. Ulangi dari awal.');
          return;
        }
        await AppLockService.instance.setPin(pin);
        setState(() { _setup = false; _unlocked = true; });
      } else if (await AppLockService.instance.verifyPin(pin)) {
        setState(() { _unlocked = true; _error = null; });
      } else {
        setState(() => _error = 'PIN tidak sesuai.');
      }
    } catch (e) {
      final message = e.toString().replaceFirst('Bad state: ', '');
      setState(() => _error = message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _unlockBiometric() async {
    final ok = await AppLockService.instance.authenticateBiometric();
    if (ok && mounted) setState(() => _unlocked = true);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return const MaterialApp(home: Scaffold(body: Center(child: CircularProgressIndicator())));
    }
    if (_unlocked) return const DashboardScreen();
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.light,
      theme: AppTheme.isDark
          ? AppTheme.dark(AppTheme.seed)
          : AppTheme.light(AppTheme.seed),
      home: PinLockView(
        setup: _setup,
        busy: _busy,
        error: _error,
        onSubmit: _submitPin,
        onBiometric: !_setup && _biometric ? _unlockBiometric : null,
      ),
    );
  }
}
