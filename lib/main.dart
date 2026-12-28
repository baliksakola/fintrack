import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'core/backup/auto_backup.dart';
import 'core/database/app_database.dart';
import 'core/security/app_lock_gate.dart';
import 'core/notifications/bill_notification_service.dart';
import 'core/privacy/app_preferences.dart';
import 'core/shortcuts/quick_entry.dart';
import 'core/theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID');
  await AppPreferences.load();
  unawaited(QuickEntry.initialize());
  final db = await AppDatabase.open();
  runApp(ProviderScope(
    overrides: [databaseProvider.overrideWithValue(db)],
    child: const FinTrackApp(),
  ));

  // Non-essential startup work runs after the first screen can be displayed.
  unawaited(_initializeBackgroundServices(db));

  // Aplikasi bisa tetap di memori berhari-hari, jadi periksa lagi saat dibuka.
  AppLifecycleListener(onResume: () {
    unawaited(AutoBackup.runIfDue(db));
    _checkShortfall(db);
  });

  // Periksa lagi setiap tagihan atau saldo berubah.
  db.watchBills().listen((_) => _checkShortfall(db));
  db.watchTotalBalance().listen((_) => _checkShortfall(db));
}

Future<void> _shortfallQueue = Future.value();

/// Dijalankan berurutan agar data lama tidak menimpa yang baru.
void _checkShortfall(AppDatabase db) {
  _shortfallQueue = _shortfallQueue.then((_) async {
    try {
      await BillNotificationService.instance.syncShortfall(
        await db.watchBills().first,
        await db.watchTotalBalance().first,
        hideAmount: AppPreferences.hideBalance.value,
      );
    } catch (error) {
      debugPrint('Peringatan uang kurang gagal dijadwalkan: $error');
    }
  });
}

Future<void> _initializeBackgroundServices(AppDatabase db) async {
  try {
    await BillNotificationService.instance.initialize();
  } catch (error, stackTrace) {
    debugPrint('Gagal menginisialisasi notifikasi: $error');
    debugPrintStack(stackTrace: stackTrace);
  }

  try {
    await db.processDueRecurringTransactions();
  } catch (error, stackTrace) {
    debugPrint('Gagal memproses transaksi berulang: $error');
    debugPrintStack(stackTrace: stackTrace);
  }

  // Setelah transaksi berulang, agar ikut tersimpan.
  await AutoBackup.runIfDue(db);
}

class FinTrackApp extends StatefulWidget {
  const FinTrackApp({super.key});

  @override
  State<FinTrackApp> createState() => _FinTrackAppState();
}

class _FinTrackAppState extends State<FinTrackApp> with WidgetsBindingObserver {
  final _changes = Listenable.merge(
      [AppPreferences.themeColor, AppPreferences.themeMode]);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _changes.addListener(_apply);
  }

  @override
  void dispose() {
    _changes.removeListener(_apply);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangePlatformBrightness() => _apply();

  void _apply() {
    setState(() {});
    // Warna AppTheme dibaca langsung, jadi semua widget dibangun ulang.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      void rebuild(Element element) {
        element.markNeedsBuild();
        element.visitChildren(rebuild);
      }

      context.visitChildElements(rebuild);
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppTheme.palette;
    AppTheme.seed =
        palette[AppPreferences.themeColor.value.clamp(0, palette.length - 1)].$2;
    final mode = AppPreferences.themeMode.value;
    final dark = mode == 2 ||
        (mode == 0 &&
            WidgetsBinding.instance.platformDispatcher.platformBrightness ==
                Brightness.dark);
    AppTheme.isDark = dark;
    return MaterialApp(
      title: 'FinTrack Paday',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.light,
      theme: dark
          ? AppTheme.dark(AppTheme.seed)
          : AppTheme.light(AppTheme.seed),
      home: const AppLockGate(),
    );
  }
}
