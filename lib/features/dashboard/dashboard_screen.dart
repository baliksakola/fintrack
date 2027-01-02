import 'dart:math' as math;
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform, listEquals;
import 'package:flutter/services.dart' show SystemNavigator;
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:excel/excel.dart' as xls;
import 'package:pdf/pdf.dart' show PdfColor, PdfColors, PdfPageFormat;
import 'package:pdf/widgets.dart' as pw;
import 'package:fintrack/core/backup/auto_backup.dart';
import 'package:fintrack/core/backup/backup_crypto.dart';
import 'package:fintrack/core/csv/transaction_csv.dart';
import 'package:fintrack/core/notifications/bill_notification_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/database/app_database.dart';
import '../../core/finance/account_ledger.dart';
import '../../core/finance/balance_history.dart';
import '../../core/finance/bill_summary.dart';
import '../../core/input/calculator.dart';
import '../../core/input/rupiah_input_formatter.dart';
import '../../core/privacy/app_preferences.dart';
import '../../core/privacy/install_age.dart';
import '../../core/finance/category_summary.dart';
import '../../core/finance/transaction_search.dart';
import '../../core/security/app_lock_service.dart';
import '../../core/shortcuts/quick_entry.dart';
import '../../core/theme/app_theme.dart';

part 'account_detail.dart';
part 'activity_page.dart';
part 'bills_section.dart';
part 'catat_page.dart';
part 'ceria.dart';
part 'styles.dart';
part 'budget_section.dart';
part 'calendar_page.dart';
part 'common.dart';
part 'debt_section.dart';
part 'category_chart.dart';
part 'goals_section.dart';
part 'more_page.dart';
part 'overview_page.dart';
part 'pipo.dart';
part 'planning_page.dart';
part 'reports_page.dart';
part 'transaction_dialogs.dart';

/// Kategori bawaan yang belum disembunyikan; "Lainnya" selalu tersedia.
List<String> _defaultCategories(String type) {
  final hidden = AppPreferences.hiddenCategories.value;
  return [
    for (final c in (type == 'income' ? _incomeCategories : _expenseCategories))
      if (c == 'Lainnya' || !hidden.contains('$type|$c')) c
  ];
}

/// Kategori bawaan ditambah kategori buatan pengguna. [current] ikut
/// disertakan agar data lama dengan kategori yang sudah dihapus tetap tampil.
Future<List<String>> _categoriesFor(
  AppDatabase db, String type, [String? current]) async {
  final list = [
    ..._defaultCategories(type),
    ...await db.customCategoryNames(type),
  ];
  // Kategori yang paling sering dipakai 90 hari terakhir tampil paling atas.
  final since = DateTime.now().subtract(const Duration(days: 90));
  final counts = <String, int>{};
  for (final tx in await db.watchTransactions().first) {
    if (tx.type != type || tx.occurredAt.isBefore(since)) continue;
    final name = tx.category;
    if (name != null) counts[name] = (counts[name] ?? 0) + 1;
  }
  final ranked = rankByUsage(list, counts);
  list
    ..clear()
    ..addAll(ranked);
  if (current != null && current.isNotEmpty && !list.contains(current)) {
    list.add(current);
  }
  return list;
}

/// Format rupiah yang mengikuti pilihan "Tampilkan angka desimal".
class _RupiahFormat {
  const _RupiahFormat();
  String format(num value) => NumberFormat.currency(
        locale: 'id_ID',
        symbol: 'Rp ',
        // ",00" tidak ditampilkan; desimal hanya muncul jika memang ada.
        decimalDigits:
            AppPreferences.showDecimals.value && value % 1 != 0 ? 2 : 0,
      ).format(value);
}

const _rupiah = _RupiahFormat();

const _incomeCategories = ['Gaji', 'Bonus', 'Usaha', 'Investasi', 'Hadiah', 'Lainnya'];
const _expenseCategories = ['Makanan', 'Transportasi', 'Belanja', 'Tagihan', 'Kesehatan', 'Pendidikan', 'Hiburan', 'Lainnya'];

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  int _selectedIndex = 0;
  DateTime? _lastBackPress;

  @override
  void initState() {
    super.initState();
    AppPreferences.hideBalance.addListener(_onPrivacyChanged);
    AppPreferences.showDecimals.addListener(_onPrivacyChanged);
    AppPreferences.load();
    QuickEntry.pending.addListener(_onShortcut);
    _onShortcut();
  }

  /// Ditunda sebentar: jika aplikasi harus terkunci dulu, halaman ini sudah
  /// dibuang dan pintasan dibuka oleh halaman baru setelah PIN benar.
  void _onShortcut() {
    if (QuickEntry.pending.value == null) return;
    Future<void>.delayed(const Duration(milliseconds: 500), () {
      final type = QuickEntry.pending.value;
      if (!mounted || type == null) return;
      QuickEntry.pending.value = null;
      Navigator.of(context).popUntil((route) => route.isFirst);
      _openCatat(context, ref.read(databaseProvider), type: type);
    });
  }

  @override
  void dispose() {
    QuickEntry.pending.removeListener(_onShortcut);
    AppPreferences.hideBalance.removeListener(_onPrivacyChanged);
    AppPreferences.showDecimals.removeListener(_onPrivacyChanged);
    super.dispose();
  }

  void _onPrivacyChanged() => setState(() {});

  void _go(int index) => setState(() => _selectedIndex = index);

  static const _titles = ['Buku kas', 'Aktivitas', 'Rencana', 'Kalender', 'Lainnya', 'Dompet', 'Analisis'];

  static String _greeting(int hour) {
    if (hour >= 4 && hour < 11) return 'Selamat pagi';
    if (hour >= 11 && hour < 15) return 'Selamat siang';
    if (hour >= 15 && hour < 18) return 'Selamat sore';
    return 'Selamat malam';
  }

  Widget _ceriaShell(BuildContext context, AppDatabase db, Widget body) {
    final hidden = AppPreferences.hideBalance.value;
    final hide = _HeaderActionButton(
        color: Colors.white,
        icon: hidden
            ? Icons.visibility_off_outlined
            : Icons.visibility_outlined,
        tooltip: hidden ? 'Tampilkan saldo' : 'Sembunyikan saldo',
        onTap: AppPreferences.toggleHideBalance);
    return _CeriaShell(
      greeting: _greeting(DateTime.now().hour),
      title: _titles[_selectedIndex],
      selected: _selectedIndex,
      onSelect: _go,
      onCatat: () => _openCatat(context, db),
      onTitleTap: _selectedIndex == 0 || _selectedIndex == 5 || _selectedIndex == 6
          ? AppPreferences.toggleHideBalance
          : null,
      actions: [
        if (_selectedIndex == 0 || _selectedIndex == 6) hide,
        if (_selectedIndex == 4)
          _HeaderActionButton(
              color: Colors.white,
              icon: Icons.settings_outlined,
              tooltip: 'Pengaturan',
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                    builder: (_) => Scaffold(
                      appBar: AppBar(title: const Text('Pengaturan')),
                      body: _SettingsPage(database: db),
                    ),
                  ))),
        if (_selectedIndex == 5) ...[
          hide,
          const SizedBox(width: 8),
          _HeaderActionButton(
              color: Colors.white,
              icon: Icons.add_card_outlined,
              tooltip: 'Tambah rekening',
              onTap: () => _showAccountDialog(context, db)),
        ],
        if (_selectedIndex == 1 || _selectedIndex == 2 || _selectedIndex == 3)
          _HeaderActionButton(
              color: Colors.white,
              icon: Icons.close_rounded,
              tooltip: 'Tutup',
              onTap: () => _go(0)),
      ],
      child: body,
    );
  }

  @override
  Widget build(BuildContext context) {
    final db = ref.watch(databaseProvider);
    final pages = [
      _CeriaBook(database: db, onOpen: _go),
      _ActivityPage(database: db),
      _PlanningPage(database: db),
      _CalendarPage(database: db),
      _MorePage(database: db, onOpen: _go),
      _CeriaWallet(database: db),
      _CeriaAnalysis(database: db),
    ];
    final body = _PageFade(
      index: _selectedIndex,
      child: KeyedSubtree(
        key: ValueKey(AppPreferences.showDecimals.value),
        child: IndexedStack(index: _selectedIndex, children: pages),
      ),
    );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        // Kembali dari halaman lain menuju Ringkasan lebih dulu.
        if (_selectedIndex != 0) {
          _go(0);
          return;
        }
        final now = DateTime.now();
        final last = _lastBackPress;
        if (last != null && now.difference(last) <= const Duration(seconds: 2)) {
          SystemNavigator.pop();
          return;
        }
        _lastBackPress = now;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(const SnackBar(
            content: Text('Tekan kembali sekali lagi untuk keluar.'),
            duration: Duration(seconds: 2),
          ));
      },
      child: _ceriaShell(context, db, body),
    );
  }
}

class _HeaderActionButton extends StatelessWidget {
  const _HeaderActionButton({required this.icon, required this.tooltip, required this.onTap, this.color});
  final Color? color;
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => IconButton.outlined(
    tooltip: tooltip,
    onPressed: onTap,
    style: IconButton.styleFrom(
      minimumSize: const Size(44, 44),
      side: BorderSide(color: (color ?? AppTheme.ink).withValues(alpha: 0.2)),
      foregroundColor: color ?? Theme.of(context).colorScheme.primary,
    ),
    icon: Icon(icon, size: 21),
  );
}
