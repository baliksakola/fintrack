import 'dart:math' as math;
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform, listEquals;
import 'package:flutter/services.dart' show SystemNavigator;
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:excel/excel.dart' as xls;
import 'package:pdf/widgets.dart' as pw;
import 'package:fintrack/core/backup/auto_backup.dart';
import 'package:fintrack/core/backup/backup_crypto.dart';
import 'package:fintrack/core/csv/transaction_csv.dart';
import 'package:fintrack/core/notifications/bill_notification_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/database/app_database.dart';
import '../../core/finance/bill_summary.dart';
import '../../core/input/rupiah_input_formatter.dart';
import '../../core/privacy/app_preferences.dart';
import '../../core/privacy/install_age.dart';
import '../../core/finance/category_summary.dart';
import '../../core/security/app_lock_service.dart';
import '../../core/theme/app_theme.dart';

part 'activity_page.dart';
part 'bills_section.dart';
part 'budget_section.dart';
part 'calendar_page.dart';
part 'common.dart';
part 'debt_section.dart';
part 'category_chart.dart';
part 'goals_section.dart';
part 'more_page.dart';
part 'overview_page.dart';
part 'planning_page.dart';
part 'reports_page.dart';
part 'transaction_dialogs.dart';

/// Kategori bawaan ditambah kategori buatan pengguna. [current] ikut
/// disertakan agar data lama dengan kategori yang sudah dihapus tetap tampil.
Future<List<String>> _categoriesFor(
  AppDatabase db, String type, [String? current]) async {
  final list = [
    ...(type == 'income' ? _incomeCategories : _expenseCategories),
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
        decimalDigits: AppPreferences.showDecimals.value ? 2 : 0,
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
  }

  @override
  void dispose() {
    AppPreferences.hideBalance.removeListener(_onPrivacyChanged);
    AppPreferences.showDecimals.removeListener(_onPrivacyChanged);
    super.dispose();
  }

  void _onPrivacyChanged() => setState(() {});

  static const _titles = ['Beranda', 'Aktivitas', 'Rencana', 'Kalender Keuangan', 'Lainnya'];

  static String _greeting(int hour) {
    if (hour >= 4 && hour < 11) return 'Selamat pagi';
    if (hour >= 11 && hour < 15) return 'Selamat siang';
    if (hour >= 15 && hour < 18) return 'Selamat sore';
    return 'Selamat malam';
  }

  @override
  Widget build(BuildContext context) {
    final db = ref.watch(databaseProvider);
    final pages = [
      _OverviewPage(database: db),
      _ActivityPage(database: db),
      _PlanningPage(database: db),
      _CalendarPage(database: db),
      _MorePage(database: db),
    ];

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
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
      child: Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 13, 16, 13),
              color: Theme.of(context).scaffoldBackgroundColor,
              child: Row(children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.11),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(Icons.account_balance_wallet_rounded,
                    color: Theme.of(context).colorScheme.primary, size: 23),
                ),
                const SizedBox(width: 12),
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_greeting(DateTime.now().hour), style: TextStyle(fontSize: 11,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w500)),
                    const SizedBox(height: 2),
                    Text(_selectedIndex == 0 ? 'FinTrack Paday' : _titles[_selectedIndex],
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 18,
                        fontWeight: FontWeight.w800, letterSpacing: -0.5)),
                  ],
                )),
                if (_selectedIndex == 0) ...[
                  _HeaderActionButton(
                    icon: AppPreferences.hideBalance.value
                        ? Icons.visibility_off_rounded
                        : Icons.visibility_rounded,
                    tooltip: AppPreferences.hideBalance.value
                        ? 'Tampilkan saldo'
                        : 'Sembunyikan saldo',
                    onTap: AppPreferences.toggleHideBalance),
                  const SizedBox(width: 7),
                ],
                _HeaderActionButton(icon: Icons.add_card_rounded, tooltip: 'Tambah rekening',
                  onTap: () => _showAccountDialog(context, db)),
                const SizedBox(width: 7),
                _HeaderActionButton(icon: Icons.tune_rounded, tooltip: 'Pengaturan dan lainnya',
                  onTap: () => setState(() => _selectedIndex = 4)),
              ]),
            ),
            Expanded(
              child: _PageFade(
                index: _selectedIndex,
                child: KeyedSubtree(
                  key: ValueKey(AppPreferences.showDecimals.value),
                  child: IndexedStack(index: _selectedIndex, children: pages),
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: _selectedIndex <= 1
          ? FloatingActionButton(
              tooltip: 'Catat cepat',
              onPressed: () => _showQuickExpense(context, db),
              child: const Icon(Icons.add_rounded),
            )
          : null,
      bottomNavigationBar: NavigationBar(
            selectedIndex: _selectedIndex,
            onDestinationSelected: (index) => setState(() => _selectedIndex = index),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home_rounded),
                label: 'Beranda',
              ),
              NavigationDestination(
                icon: Icon(Icons.receipt_long_outlined),
                selectedIcon: Icon(Icons.receipt_long_rounded),
                label: 'Aktivitas',
              ),
              NavigationDestination(
                icon: Icon(Icons.event_note_outlined),
                selectedIcon: Icon(Icons.event_note_rounded),
                label: 'Rencana',
              ),
              NavigationDestination(
                icon: Icon(Icons.calendar_month_outlined),
                selectedIcon: Icon(Icons.calendar_month_rounded),
                label: 'Kalender',
              ),
              NavigationDestination(
                icon: Icon(Icons.more_horiz),
                selectedIcon: Icon(Icons.more_horiz_rounded),
                label: 'Lainnya',
              ),
            ],
      ),
      ),
    );
  }
}

class _HeaderActionButton extends StatelessWidget {
  const _HeaderActionButton({required this.icon, required this.tooltip, required this.onTap});
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Tooltip(message: tooltip, child: Material(
    color: Theme.of(context).colorScheme.surface,
    shape: CircleBorder(side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant)),
    child: InkWell(customBorder: const CircleBorder(), onTap: onTap,
      child: SizedBox(width: 40, height: 40,
        child: Icon(icon, color: Theme.of(context).colorScheme.onSurface, size: 20))),
  ));
}
