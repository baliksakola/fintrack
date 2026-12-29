import 'dart:io';

import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:fintrack/core/database/app_database.dart';
import 'package:fintrack/core/theme/app_theme.dart';
import 'package:fintrack/features/dashboard/dashboard_screen.dart';

Future<void> _font(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final p in paths) {
    loader.addFont(Future.value(
        ByteData.sublistView(File(p).readAsBytesSync())));
  }
  await loader.load();
}

void main() {
  for (final (dark, seed, tag) in [
    (false, const Color(0xFFC2406F), 'terang'),
    (true, const Color(0xFFC2406F), 'gelap'),
    (false, const Color(0xFF2F7FD1), 'biru'),
    (true, const Color(0xFF2E8B57), 'hijau-gelap'),
  ]) {
    testWidgets('screenshot $tag', (tester) async {
      await initializeDateFormatting('id_ID');
      await tester.runAsync(() async {
        await _font('PlusJakartaSans', [
          for (final w in [400, 500, 600, 700, 800])
            'assets/fonts/PlusJakartaSans-$w.ttf'
        ]);
        await _font('MaterialIcons', [
          '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf'
        ]);
      });
      const storage =
          MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
      tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(storage, (_) async => null);
      tester.view.physicalSize = const Size(780, 1688);
      tester.view.devicePixelRatio = 2;
      debugDisableShadows = false;
      AppTheme.isDark = dark;
      AppTheme.seed = seed;

      // Data contoh, bukan data pengguna.
      final db = AppDatabase(NativeDatabase.memory());
      await db.addAccount('Dompet', 'Tunai', 750000);
      await db.addAccount('Bank', 'Bank', 4200000);
      final id = (await db.select(db.accounts).get())
          .firstWhere((a) => a.type == 'Tunai')
          .id;
      await db.addIncome(
          accountId: id, amount: 500000, title: 'Uang saku', category: 'Gaji');
      await db.addSplitExpense(accountId: id, parts: [
        (category: 'Makanan', amount: 85000),
        (category: 'Belanja', amount: 120000),
      ]);
      final now = DateTime.now();
      await db.addExpense(
          accountId: id, amount: 70000, title: 'Lalu', category: 'Makanan',
          date: DateTime(now.year, now.month - 1, 1));
      await db.addBill(
          title: 'Internet',
          category: 'Tagihan',
          amount: 350000,
          dueDate: DateTime(now.year, now.month + 1, 0),
          isMonthly: true);

      await tester.pumpWidget(ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: dark
              ? AppTheme.dark(seed)
              : AppTheme.light(seed),
          home: const DashboardScreen(),
        ),
      ));

      Future<void> settle() async {
        for (var i = 0; i < 10; i++) {
          await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 30)));
          await tester.pump(const Duration(milliseconds: 100));
        }
      }

      Future<void> shot(String name) async {
        await settle();
        await expectLater(find.byType(MaterialApp),
            matchesGoldenFile('out/$tag-$name.png'));
      }

      await shot('1-sarang');
      for (final (n, tab) in [(2, 'Dompet'), (3, 'Analisis'), (4, 'Lainnya')]) {
        await tester.tap(find.text(tab).last);
        await shot('$n-${tab.toLowerCase()}');
        if (tab == 'Dompet') {
          final tile = find.widgetWithText(ListTile, 'Dompet');
          await tester.ensureVisible(tile);
          await settle();
          await tester.tap(tile);
          await shot('7-detail-akun');
          await tester.tap(find.text('Analisis'));
          await shot('8-detail-analisis');
          await tester.tap(find.byTooltip('Tutup'));
          await settle();
        }
      }
      await tester.tap(find.byTooltip('Pengaturan'));
      await shot('6-pengaturan');
      await tester.pageBack();
      await settle();
      await tester.tap(find.text('Buku kas').last);
      await settle();
      await tester.tap(find.byTooltip('Catat'));
      await settle();
      for (final key in ['2', '5', '000']) {
        await tester.tap(find.widgetWithText(TextButton, key));
        await tester.pump();
      }
      await tester.tap(find.text('+ Pisah'));
      await shot('5-catat');

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
      await db.closeDatabase();
      debugDisableShadows = true;
      AppTheme.isDark = false;
      AppTheme.seed = AppTheme.accent;
    });
  }
}
