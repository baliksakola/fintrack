import 'package:flutter/services.dart' show MethodChannel;
import 'package:material_ui/material_ui.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fintrack/core/database/app_database.dart';
import 'package:fintrack/core/theme/app_theme.dart';
import 'package:fintrack/features/dashboard/dashboard_screen.dart';

/// Lepas widget lebih dulu agar langganan stream Drift selesai sebelum
/// database ditutup; tanpa ini penutupan bisa menggantung di waktu tiruan.
Future<void> _disposeDashboard(WidgetTester tester, AppDatabase db) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
  await db.closeDatabase();
}

void main() {
  testWidgets('dashboard fits compact phone width without layout overflow', (tester) async {
    await initializeDateFormatting('id_ID');
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final db = AppDatabase(NativeDatabase.memory());
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          theme: ThemeData(brightness: Brightness.dark),
          home: const DashboardScreen(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Buku kas'), findsWidgets);
    expect(find.text('Total saldo'), findsOneWidget);
    expect(find.byTooltip('Catat'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await _disposeDashboard(tester, db);
  });

  testWidgets('dashboard remains usable with larger text scaling', (tester) async {
    await initializeDateFormatting('id_ID');
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final db = AppDatabase(NativeDatabase.memory());
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
            child: const DashboardScreen(),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Buku kas'), findsWidgets);
    expect(find.text('Total saldo'), findsOneWidget);
    expect(find.byTooltip('Catat'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await _disposeDashboard(tester, db);
  });

  testWidgets('dashboard cash flow excludes archived account transactions', (tester) async {
    await initializeDateFormatting('id_ID');
    final db = AppDatabase(NativeDatabase.memory());

    await db.addAccount('Aktif', 'Bank', 1000);
    await db.addAccount('Arsip', 'Bank', 9000);
    final accounts = await db.getAllAccounts();
    final active = accounts.firstWhere((account) => account.name == 'Aktif');
    final archived = accounts.firstWhere((account) => account.name == 'Arsip');

    await db.addIncome(
      accountId: active.id,
      amount: 500,
      title: 'Pemasukan aktif',
    );
    await db.addExpense(
      accountId: active.id,
      amount: 100,
      title: 'Pengeluaran aktif',
    );
    await db.addIncome(
      accountId: archived.id,
      amount: 7000,
      title: 'Pemasukan arsip',
    );
    await db.addExpense(
      accountId: archived.id,
      amount: 3000,
      title: 'Pengeluaran arsip',
    );
    await db.customStatement(
      'UPDATE accounts SET archived = 1 WHERE id = ?',
      [archived.id],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: const MaterialApp(home: DashboardScreen()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(await db.watchTotalBalance().first, 1400);
    expect(find.text('Rp 1.400'), findsOneWidget);
    final balanceCard = find.byKey(const Key('balance-card'));
    expect(find.descendant(of: balanceCard, matching: find.text('Rp 500')), findsOneWidget);
    expect(find.descendant(of: balanceCard, matching: find.text('Rp 100')), findsOneWidget);
    expect(find.text('Rp 7.000'), findsNothing);
    expect(find.text('Rp 3.000'), findsNothing);
    expect(tester.takeException(), isNull);

    await _disposeDashboard(tester, db);
  });

  testWidgets('FinTrack dashboard renders', (tester) async {
    await initializeDateFormatting('id_ID');
    final db = AppDatabase(NativeDatabase.memory());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: const MaterialApp(home: DashboardScreen()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Buku kas'), findsWidgets);
    expect(find.text('Total saldo'), findsOneWidget);
    expect(find.byTooltip('Catat'), findsOneWidget);
    expect(find.text('Prediksi kondisi keuangan'), findsNothing);
    for (final tab in ['Buku kas', 'Analisis', 'Dompet', 'Lainnya']) {
      expect(find.text(tab), findsWidgets, reason: tab);
    }

    await tester.tap(find.text('Lainnya').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kalender'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Tutup'), findsOneWidget);
    await tester.tap(find.byTooltip('Tutup'));
    await tester.pumpAndSettle();
    expect(find.text('Buku kas'), findsWidgets);

    await _disposeDashboard(tester, db);
  });

  testWidgets('activity groups transactions by date and opens actions', (tester) async {
    await initializeDateFormatting('id_ID');
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final db = AppDatabase(NativeDatabase.memory());
    await db.addAccount('Aktif', 'Bank', 1000);
    final account = (await db.getAllAccounts()).single;
    await db.addExpense(accountId: account.id, amount: 100, title: 'Makan siang');

    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: const MaterialApp(home: DashboardScreen()),
      ),
    );
    await tester.pump();
    await tester.tap(find.text('Lainnya').last);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.text('Cari'));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Hari ini'), findsOneWidget);
    final row = find.text('Makan siang');
    await tester.ensureVisible(row);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(row);
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Edit'), findsOneWidget);
    expect(find.text('Hapus'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await _disposeDashboard(tester, db);
  });

  testWidgets('entry forms fit a compact phone width', (tester) async {
    await initializeDateFormatting('id_ID');
    // Penyimpanan aman tidak tersedia di lingkungan tes.
    const storage = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
    tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(storage, (_) async => null);
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(storage, null));
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final db = AppDatabase(NativeDatabase.memory());
    await db.addAccount('Rekening dengan nama yang cukup panjang', 'Bank', 1000);
    // Transfer membutuhkan dua rekening.
    await db.addAccount('Dompet', 'Tunai', 0);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: const MaterialApp(home: DashboardScreen()),
      ),
    );
    await tester.pump();

    Future<void> settleDatabase() async {
      for (var i = 0; i < 10; i++) {
        // Beri waktu nyata untuk kueri database, lalu proses frame.
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await tester.tap(find.text('Dompet').last);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.byTooltip('Tambah rekening'));
    await settleDatabase();
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Batal'));
    await tester.pump(const Duration(milliseconds: 600));

    await tester.tap(find.text('Buku kas').last);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.byTooltip('Catat'));
    await settleDatabase();
    expect(find.text('Catatan baru'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Pindah'));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Dari rekening'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, '5'));
    await tester.tap(find.widgetWithText(TextButton, '000'));
    await tester.pump();
    expect(find.text('5.000'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byTooltip('Batal'));
    await tester.pump(const Duration(milliseconds: 600));

    await _disposeDashboard(tester, db);
  });

  testWidgets('balance can be hidden from the overview', (tester) async {
    await initializeDateFormatting('id_ID');
    const storage = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
    tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(storage, (_) async => null);
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(storage, null));

    final db = AppDatabase(NativeDatabase.memory());
    await db.addAccount('Aktif', 'Bank', 1400);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: const MaterialApp(home: DashboardScreen()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Rp 1.400'), findsWidgets);

    await tester.tap(find.byTooltip('Sembunyikan saldo'));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Rp 1.400'), findsNothing);
    expect(find.text('Rp ••••••'), findsWidgets);

    await tester.tap(find.byTooltip('Tampilkan saldo'));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Rp 1.400'), findsWidgets);

    await _disposeDashboard(tester, db);
  });

  testWidgets('shows safe-to-spend and installments per loan', (tester) async {
    await initializeDateFormatting('id_ID');
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final db = AppDatabase(NativeDatabase.memory());
    await db.addAccount('Aktif', 'Bank', 1000);
    final now = DateTime.now();
    await db.addBill(
      title: 'Pinjaman A',
      category: 'Tagihan',
      amount: 1500,
      dueDate: DateTime(now.year, now.month, 1),
      isMonthly: true,
      repeatUntil: DateTime(now.year, now.month + 2, 1),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: const MaterialApp(home: DashboardScreen()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));
    final shortfall = find.text('Kurang untuk tagihan bulan ini');
    await tester.scrollUntilVisible(shortfall, 150,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('Rp 500'), findsOneWidget);

    await tester.tap(find.text('Lainnya').last);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.text('Tagihan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Per pinjaman'));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Pinjaman A'), findsOneWidget);
    expect(find.text('Sisa Rp 4.500'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await _disposeDashboard(tester, db);
  });

  testWidgets('Pipo: menu bawah dan kalkulator pada layar kecil', (tester) async {
    await initializeDateFormatting('id_ID');
    // Penyimpanan aman tidak tersedia di lingkungan tes.
    const storage = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
    tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(storage, (_) async => null);
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(storage, null));
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final db = AppDatabase(NativeDatabase.memory());
    await db.addAccount('Dompet saku', 'Tunai', 1400);
    final account = (await db.select(db.accounts).get()).single;
    await db.addExpense(
        accountId: account.id,
        amount: 400,
        title: 'Jajan',
        category: 'Makanan');
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          theme: AppTheme.light(AppTheme.accent),
          home: const DashboardScreen(),
        ),
      ),
    );
    Future<void> settle() async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
    }

    await settle();
    for (final tab in ['Dompet', 'Analisis', 'Lainnya', 'Buku kas']) {
      await tester.tap(find.text(tab).last);
      await settle();
      expect(tester.takeException(), isNull, reason: tab);
      if (tab == 'Dompet') {
        expect(find.text('Perkembangan saldo'), findsOneWidget);
        final tile = find.widgetWithText(ListTile, 'Dompet saku');
        await tester.ensureVisible(tile);
        await settle();
        await tester.tap(tile);
        await settle();
        expect(find.text('Detail akun'), findsOneWidget);
        expect(find.text('Jajan'), findsOneWidget);
        expect(tester.takeException(), isNull, reason: 'Detail akun');
        await tester.tap(find.text('Analisis'));
        await settle();
        expect(find.text('Tanggal'), findsOneWidget);
        await tester.tap(find.text('Tren'));
        await settle();
        expect(tester.takeException(), isNull, reason: 'Tren');
        await tester.tap(find.byKey(const Key('pilih-periode')));
        await settle();
        await tester.tap(find.text('30 hari terakhir'));
        await settle();
        expect(tester.takeException(), isNull, reason: 'Periode');
        // Geser ke bulan sebelumnya: transaksi bulan ini tidak tampil.
        await tester.fling(find.text('Tren'), const Offset(300, 0), 1200);
        await settle();
        expect(find.text('Belum ada transaksi di periode ini.'), findsOneWidget);
        expect(tester.takeException(), isNull, reason: 'Geser bulan');
        await tester.tap(find.byTooltip('Tutup'));
        await settle();
      }
      if (tab == 'Lainnya') {
        await tester.tap(find.byTooltip('Pengaturan'));
        await settle();
        expect(find.text('Keamanan'), findsOneWidget);
        expect(tester.takeException(), isNull, reason: 'Pengaturan');
        await tester.pageBack();
        await settle();
      }
      if (tab == 'Analisis') {
        await tester.tap(find.text('Bersih'));
        await settle();
        expect(find.text('Masuk dan keluar'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    }

    // Riwayat dengan ikon kategori, dibuka dari menu Lainnya.
    await tester.tap(find.text('Lainnya').last);
    await settle();
    await tester.tap(find.text('Cari'));
    await settle();
    expect(find.text('Hari ini'), findsWidgets);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byTooltip('Tutup'));
    await settle();

    await tester.tap(find.byTooltip('Catat'));
    // Kueri database selesai di waktu nyata, bukan waktu tiruan.
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Catatan baru'), findsOneWidget);
    for (final key in ['2', '000', '+', '3', '000']) {
      await tester.tap(find.widgetWithText(TextButton, key));
      await tester.pump();
    }
    expect(find.text('5.000'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('+ Pisah'));
    await tester.pump();
    expect(find.text('1 bagian · total 5.000'), findsOneWidget);
    expect(find.byType(InputChip), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byTooltip('Batal'));
    await tester.pumpAndSettle();

    await _disposeDashboard(tester, db);
  });
}
