part of 'dashboard_screen.dart';

class AppSecuritySection extends StatefulWidget {
  const AppSecuritySection({super.key});

  @override
  State<AppSecuritySection> createState() => _AppSecuritySectionState();
}

class _AppSecuritySectionState extends State<AppSecuritySection> {
  bool _enabled = false;
  bool _available = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final values = await Future.wait([
      AppLockService.instance.biometricEnabled(),
      AppLockService.instance.canUseBiometrics(),
    ]);
    if (!mounted) return;
    setState(() {
      _enabled = values[0];
      _available = values[1];
      _loading = false;
    });
  }

  Future<void> _toggle(bool value) async {
    try {
      await AppLockService.instance.setBiometricEnabled(value);
      if (!mounted) return;
      setState(() => _enabled = value);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(value ? 'Biometrik diaktifkan.' : 'Biometrik dinonaktifkan. PIN tetap aktif.'),
      ));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) => Card(
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const ListTile(
        leading: _MenuIcon(Icons.shield_rounded),
        title: Text('Keamanan aplikasi'),
        subtitle: Text('Aplikasi dikunci dengan PIN 6 angka. PIN disimpan secara aman di perangkat.'),
      ),
      SwitchListTile(
        value: _enabled,
        onChanged: _loading || !_available ? null : _toggle,
        title: const Text('Buka dengan biometrik'),
        subtitle: Text(_available ? 'Gunakan sidik jari atau wajah yang terdaftar di perangkat.' : 'Biometrik belum tersedia atau belum diatur pada perangkat.'),
        secondary: const _MenuIcon(Icons.fingerprint_rounded),
      ),
    ]),
  );
}

class _MorePage extends StatelessWidget {
  const _MorePage({required this.database, required this.onOpen});
  final AppDatabase database;
  final ValueChanged<int> onOpen;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
    children: [
      _CeriaTiles(database: database, onOpen: onOpen),
    ],
  );
}

/// Keamanan, pengingat, tampilan, dan data dikumpulkan di satu halaman.
class _SettingsPage extends StatelessWidget {
  const _SettingsPage({required this.database});
  final AppDatabase database;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
    children: [
      Text('Keamanan', style: Theme.of(context).textTheme.titleSmall?.copyWith(
        fontWeight: FontWeight.w700,
      )),
      const SizedBox(height: 8),
      const AppSecuritySection(),
      const SizedBox(height: 16),
      const _DailyReminderCard(),
      const SizedBox(height: 16),
      Text('Tampilan', style: Theme.of(context).textTheme.titleSmall?.copyWith(
        fontWeight: FontWeight.w700,
      )),
      const SizedBox(height: 8),
      const _AppearanceCard(),
      const SizedBox(height: 16),
      Text('Data', style: Theme.of(context).textTheme.titleSmall?.copyWith(
        fontWeight: FontWeight.w700,
      )),
      const SizedBox(height: 8),
      Card(
        clipBehavior: Clip.antiAlias,
        child: Column(children: [
          ListTile(
            leading: const _MenuIcon(Icons.upload_file_rounded),
            title: const Text('Ekspor CSV'),
            subtitle: const Text('Semua transaksi, bisa dibuka di Excel.'),
            onTap: () => _exportCsv(context, database),
          ),
          const Divider(height: 1, indent: 56),
          ListTile(
            leading: const _MenuIcon(Icons.download_rounded),
            title: const Text('Impor CSV'),
            subtitle: const Text('Tambah transaksi dari file CSV.'),
            onTap: () => _importCsv(context, database),
          ),
          const Divider(height: 1, indent: 56),
          BackupSection(database: database),
        ]),
      ),
      const SizedBox(height: 16),
      Card(
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          leading: _MenuIcon(Icons.delete_forever_rounded,
              color: Theme.of(context).colorScheme.error),
          title: Text('Hapus semua data',
              style: TextStyle(color: Theme.of(context).colorScheme.error)),
          subtitle: const Text('Kosongkan seluruh transaksi, rekening, dan pengaturan keuangan.'),
          onTap: () => _confirmDeleteAll(context, database),
        ),
      ),
    ],
  );
}

Future<void> _confirmDeleteAll(BuildContext context, AppDatabase database) async {
  final messenger = ScaffoldMessenger.of(context);
  final first = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Hapus semua data?'),
      content: const Text(
          'Semua rekening, transaksi, anggaran, tagihan, utang, target, dan foto struk '
          'akan dihapus dari perangkat ini. Buat backup dulu jika data masih dibutuhkan. '
          'Tindakan ini tidak bisa dibatalkan.'),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal')),
        FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: Theme.of(dialogContext).colorScheme.error),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Lanjut')),
      ],
    ),
  );
  if (first != true || !context.mounted) return;
  final controller = TextEditingController();
  final sure = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (dialogContext, setState) => AlertDialog(
        title: const Text('Konfirmasi terakhir'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Ketik HAPUS untuk melanjutkan'),
          onChanged: (_) => setState(() {}),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal')),
          FilledButton(
              style: FilledButton.styleFrom(
                  backgroundColor: Theme.of(dialogContext).colorScheme.error),
              onPressed: controller.text.trim().toUpperCase() == 'HAPUS'
                  ? () => Navigator.pop(dialogContext, true)
                  : null,
              child: const Text('Hapus semua')),
        ],
      ),
    ),
  );
  controller.dispose();
  if (sure != true) return;
  try {
    await database.deleteAllData();
    messenger.showSnackBar(const SnackBar(content: Text('Semua data sudah dihapus.')));
  } catch (e) {
    messenger.showSnackBar(SnackBar(content: Text('Data gagal dihapus: $e')));
  }
}

class _AppearanceCard extends StatelessWidget {
  const _AppearanceCard();

  Future<void> _pickColor(BuildContext context) async {
    final chosen = await showDialog<int>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Warna tema'),
        content: Wrap(
          spacing: 14,
          runSpacing: 14,
          children: [
            for (var i = 0; i < AppTheme.palette.length; i++)
              Semantics(
                button: true,
                label: AppTheme.palette[i].$1,
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => Navigator.pop(dialogContext, i),
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppTheme.palette[i].$2,
                      shape: BoxShape.circle,
                    ),
                    child: AppPreferences.themeColor.value == i
                        ? const Icon(Icons.check_rounded, color: Colors.white)
                        : null,
                  ),
                ),
              ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Tutup')),
        ],
      ),
    );
    if (chosen != null) await AppPreferences.setThemeColor(chosen);
  }

  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    child: Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
        child: ValueListenableBuilder<int>(
          valueListenable: AppPreferences.themeMode,
          builder: (context, mode, _) => Wrap(spacing: 8, children: [
            for (final (value, label) in const [
              (0, 'Ikuti HP'),
              (1, 'Terang'),
              (2, 'Gelap'),
            ])
              ChoiceChip(
                label: Text(label),
                selected: mode == value,
                onSelected: (_) => AppPreferences.setThemeMode(value),
              ),
          ]),
        ),
      ),
      ValueListenableBuilder<bool>(
        valueListenable: AppPreferences.showDecimals,
        builder: (context, value, _) => SwitchListTile(
          secondary: const _MenuIcon(Icons.pin_outlined),
          title: const Text('Tampilkan angka desimal'),
          subtitle: const Text('Contoh: Rp 1.500.000,00'),
          value: value,
          onChanged: AppPreferences.setShowDecimals,
        ),
      ),
      const Divider(height: 1, indent: 56),
      ValueListenableBuilder<int>(
        valueListenable: AppPreferences.themeColor,
        builder: (context, index, _) {
          final entry = AppTheme.palette[index.clamp(0, AppTheme.palette.length - 1)];
          return ListTile(
            leading: const _MenuIcon(Icons.palette_outlined),
            title: const Text('Warna tema'),
            subtitle: Text(entry.$1),
            trailing: CircleAvatar(radius: 12, backgroundColor: entry.$2),
            onTap: () => _pickColor(context),
          );
        },
      ),
    ]),
  );
}

class BackupSection extends StatefulWidget {
  const BackupSection({super.key, required this.database});

  final AppDatabase database;

  @override
  State<BackupSection> createState() => _BackupSectionState();
}

class _BackupSectionState extends State<BackupSection> {
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    AutoBackup.loadStatus();
  }

  // Pemilih folder mengunci aplikasi, jadi penyimpanan tidak boleh
  // bergantung pada halaman ini masih terpasang.
  Future<void> _toggleAutoBackup() async {
    if (AutoBackup.status.value != null) {
      await AutoBackup.disable();
      return;
    }
    final password = await _askPassword(confirm: true);
    if (password == null) return;
    try {
      await AutoBackup.enable(widget.database, password);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Backup otomatis gagal diaktifkan: $e')),
        );
      }
    }
  }

  Future<String?> _askPassword({required bool confirm}) async {
    final password = TextEditingController();
    final confirmation = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(scrollable: true, 
        title: Text(confirm ? 'Buat kata sandi backup' : 'Kata sandi backup'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: password,
              obscureText: true,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.lock_outline_rounded), labelText: 'Kata sandi (minimal 10 karakter)',
              ),
            ), const SizedBox(height: 12),
            if (confirm) TextField(
              controller: confirmation,
              obscureText: true,
              decoration: const InputDecoration(prefixIcon: Icon(Icons.lock_outline_rounded), labelText: 'Ulangi kata sandi'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              if (password.text.length < 10 ||
                  (confirm && password.text != confirmation.text)) {
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  SnackBar(
                    content: Text(password.text.length < 10
                      ? 'Kata sandi minimal 10 karakter.'
                      : 'Konfirmasi kata sandi tidak sama.'),
                  ),
                );
                return;
              }
              Navigator.pop(dialogContext, password.text);
            },
            child: const Text('Lanjutkan'),
          ),
        ],
      ),
    );
    password.dispose();
    confirmation.dispose();
    return result;
  }

  Future<void> _exportBackup() async {
    final password = await _askPassword(confirm: true);
    if (password == null || !mounted) return;
    setState(() => _busy = true);
    try {
      final json = await widget.database.exportBackupJson();
      final encrypted = await BackupCrypto.encrypt(
        plaintext: json,
        password: password,
      );
      final stamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
      final path = await FilePicker.platform.saveFile(
        dialogTitle: 'Simpan backup FinTrack terenkripsi',
        fileName: 'fintrack_backup_$stamp.ftbackup',
        type: FileType.custom,
        allowedExtensions: ['ftbackup'],
        bytes: Uint8List.fromList(utf8.encode(encrypted)),
      );
      if (path != null) await AppPreferences.markBackupDone();
      if (!mounted) return;
      if (path != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Backup terenkripsi berhasil disimpan.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal membuat backup: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _importBackup() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Pulihkan backup?'),
        content: const Text(
          'Pemulihan akan mengganti seluruh data FinTrack saat ini. '
          'Buat backup terbaru sebelum melanjutkan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Pilih file backup'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final password = await _askPassword(confirm: false);
    if (password == null || !mounted) return;

    setState(() => _busy = true);
    try {
      final result = await FilePicker.platform.pickFiles(
        dialogTitle: 'Pilih backup FinTrack terenkripsi',
        // iOS tidak mengenal ekstensi .ftbackup, jadi semua file ditampilkan.
        type: defaultTargetPlatform == TargetPlatform.iOS
            ? FileType.any
            : FileType.custom,
        allowedExtensions: defaultTargetPlatform == TargetPlatform.iOS
            ? null
            : ['ftbackup'],
        withData: true,
      );
      if (result == null || result.files.single.bytes == null) return;
      final encrypted = utf8.decode(result.files.single.bytes!);
      final source = await BackupCrypto.decrypt(
        encrypted: encrypted,
        password: password,
      );
      await widget.database.restoreBackupJson(source);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Backup berhasil dipulihkan.')),
      );
    } on FormatException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Backup tidak dapat dibuka: $e')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memulihkan backup: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      ListTile(
        leading: const _MenuIcon(Icons.backup_rounded),
        title: const Text('Buat backup'),
        subtitle: const Text('Simpan salinan data, dienkripsi dengan kata sandi.'),
        trailing: const Icon(Icons.chevron_right),
        enabled: !_busy,
        onTap: _exportBackup,
      ),
        const Divider(height: 1, indent: 56),
        ValueListenableBuilder<String?>(
          valueListenable: AutoBackup.status,
          builder: (context, status, _) => SwitchListTile(
            secondary: const _MenuIcon(Icons.cloud_sync_rounded),
            title: const Text('Backup otomatis'),
            subtitle: Text(status ?? (defaultTargetPlatform == TargetPlatform.iOS
                ? 'Tiap hari saat aplikasi dibuka, ke folder FinTrack di aplikasi File.'
                : 'Tiap hari saat aplikasi dibuka, ke folder pilihan Anda.')),
            value: status != null,
            onChanged: _busy ? null : (_) => _toggleAutoBackup(),
          ),
        ),
      const Divider(height: 1, indent: 56),
      ListTile(
        leading: const _MenuIcon(Icons.restore_rounded),
        title: const Text('Pulihkan backup'),
        subtitle: const Text('Kembalikan data dari file backup.'),
        trailing: const Icon(Icons.chevron_right),
        enabled: !_busy,
        onTap: _importBackup,
      ),
      if (_busy) const Padding(
        padding: EdgeInsets.only(top: 8),
        child: LinearProgressIndicator(),
      ),
    ],
  );
}

class _CategoriesPage extends StatelessWidget {
  const _CategoriesPage({required this.database});
  final AppDatabase database;

  Future<void> _add(BuildContext context) async {
    var name = '';
    var type = 'expense';
    var parent = '';
    final custom = {
      'expense': await database.customCategoryNames('expense'),
      'income': await database.customCategoryNames('income'),
    };
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          scrollable: true,
          title: const Text('Tambah kategori'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(
              textCapitalization: TextCapitalization.words,
              maxLength: 40,
              onChanged: (value) => name = value,
              decoration: const InputDecoration(labelText: 'Nama kategori'),
            ),
            DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: type,
              items: const [
                DropdownMenuItem(value: 'expense', child: Text('Pengeluaran')),
                DropdownMenuItem(value: 'income', child: Text('Pemasukan')),
              ],
              onChanged: (value) => setState(() {
                type = value ?? type;
                parent = '';
              }),
              decoration: const InputDecoration(labelText: 'Jenis'),
            ),
            DropdownButtonFormField<String>(
              key: ValueKey(type),
              isExpanded: true,
              initialValue: parent,
              items: [
                const DropdownMenuItem(
                    value: '', child: Text('Tidak ada (kategori utama)')),
                for (final item in [
                  ..._defaultCategories(type),
                  ...custom[type]!,
                ])
                  if (parentCategory(item) == item)
                    DropdownMenuItem(value: item, child: Text(item)),
              ],
              onChanged: (value) => setState(() => parent = value ?? ''),
              decoration:
                  const InputDecoration(labelText: 'Subkategori dari'),
            ),
          ]),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () async {
                try {
                  final child = name.replaceAll('›', '').trim();
                  await database.addCustomCategory(
                      type,
                      parent.isEmpty || child.isEmpty
                          ? child
                          : '$parent$subcategorySeparator$child',
                      reserved: type == 'income'
                          ? _incomeCategories
                          : _expenseCategories);
                  if (dialogContext.mounted) Navigator.pop(dialogContext);
                } on ArgumentError catch (e) {
                  if (dialogContext.mounted) {
                    ScaffoldMessenger.of(dialogContext).showSnackBar(
                      SnackBar(content: Text('${e.message}')),
                    );
                  }
                }
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _hideDefault(BuildContext context, String type, String name) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Hapus kategori "$name"?'),
        content: const Text(
            'Kategori bawaan ini disembunyikan dari pilihan. Transaksi lama '
            'tidak berubah, dan Anda bisa memulihkannya kapan saja.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal')),
          FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Hapus')),
        ],
      ),
    );
    if (ok == true) await AppPreferences.setCategoryHidden(type, name, true);
  }

  Widget _section(String title) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 12, 4, 6),
        child: Text(title,
            style: TextStyle(
                fontWeight: FontWeight.w700, color: AppTheme.muted)),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Kategori saya')),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: () => _add(context),
      icon: const Icon(Icons.add),
      label: const Text('Tambah'),
    ),
    body: ValueListenableBuilder<Set<String>>(
      valueListenable: AppPreferences.hiddenCategories,
      builder: (context, hidden, _) => StreamBuilder<List<CustomCategory>>(
        stream: database.watchCustomCategories(),
        builder: (context, snapshot) {
          final items = snapshot.data ?? const <CustomCategory>[];
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
            children: [
              for (final (type, label) in const [
                ('expense', 'Bawaan - Pengeluaran'),
                ('income', 'Bawaan - Pemasukan'),
              ]) ...[
                _section(label),
                Card(
                  child: Column(children: [
                    for (final name in _defaultCategories(type))
                      ListTile(
                        dense: true,
                        title: Text(name),
                        trailing: name == 'Lainnya'
                            ? null
                            : IconButton(
                                tooltip: 'Hapus $name',
                                icon: const Icon(Icons.delete_outline),
                                onPressed: () =>
                                    _hideDefault(context, type, name),
                              ),
                      ),
                  ]),
                ),
              ],
              if (hidden.isNotEmpty)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: AppPreferences.restoreCategories,
                    icon: const Icon(Icons.restore_rounded),
                    label: const Text('Pulihkan kategori bawaan'),
                  ),
                ),
              _section('Buatan saya'),
              if (items.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text('Belum ada kategori buatan sendiri.',
                      style: TextStyle(color: AppTheme.muted)),
                ),
              for (final item in items)
                Card(
                  child: ListTile(
                    title: Text(item.name),
                    subtitle: Text(
                        item.type == 'income' ? 'Pemasukan' : 'Pengeluaran'),
                    trailing: IconButton(
                      tooltip: 'Hapus',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () =>
                          database.deleteCustomCategory(item.type, item.name),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    ),
  );
}

class _AnalysisPage extends StatelessWidget {
  const _AnalysisPage({required this.database});
  final AppDatabase database;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Analisis keuangan')),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        _WeeklyCashFlowCard(database: database),
        const SizedBox(height: 12),
        _CategoryBreakdownCard(database: database),
        const SizedBox(height: 12),
        _FinancialForecastCard(database: database),
        const SizedBox(height: 12),
        _FinancialHealthCard(database: database),
        const SizedBox(height: 12),
        _SpendingInsightsCard(database: database),
        const SizedBox(height: 12),
        _DetailedMonthlyOverview(database: database),
      ],
    ),
  );
}

Future<void> _exportCsv(BuildContext context, AppDatabase db) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    final csv = await exportTransactionsCsv(db);
    final stamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
    await FilePicker.platform.saveFile(
      dialogTitle: 'Simpan CSV',
      fileName: 'fintrack_transaksi_$stamp.csv',
      type: FileType.custom,
      allowedExtensions: ['csv'],
      bytes: Uint8List.fromList(utf8.encode(csv)),
    );
  } catch (e) {
    if (messenger.mounted) {
      messenger.showSnackBar(SnackBar(content: Text('Ekspor CSV gagal: $e')));
    }
  }
}

Future<void> _importCsv(BuildContext context, AppDatabase db) async {
  Future<void> say(String title, String message) async {
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        scrollable: true,
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  try {
    final picked = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['csv'],
      withData: true,
    );
    final bytes = picked?.files.single.bytes;
    if (bytes == null) return;
    final source = utf8.decode(bytes);
    final preview = await importTransactionsCsv(db, source, dryRun: true);
    if (!context.mounted) return;
    if (preview.added == 0) {
      await say('Tidak ada yang baru',
          '${preview.skipped} transaksi sudah ada.');
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        scrollable: true,
        title: const Text('Impor transaksi?'),
        content: Text('${preview.added} transaksi akan ditambahkan dan '
            'saldo rekening ikut berubah. ${preview.skipped} dilewati '
            'karena sudah ada.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Impor'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final result = await importTransactionsCsv(db, source);
    await say('Impor selesai', '${result.added} transaksi ditambahkan.');
  } on FormatException catch (e) {
    await say('CSV tidak bisa diimpor', e.message);
  } catch (e) {
    await say('CSV tidak bisa diimpor', '$e');
  }
}

class _DailyReminderCard extends StatefulWidget {
  const _DailyReminderCard();

  @override
  State<_DailyReminderCard> createState() => _DailyReminderCardState();
}

class _DailyReminderCardState extends State<_DailyReminderCard> {
  int? _minutes;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final value =
          await BillNotificationService.instance.dailyReminderMinutes();
      if (mounted) setState(() => _minutes = value);
    } catch (e) {
      debugPrint('Pengingat harian tidak dapat dibaca: $e');
    }
  }

  // Dialog izin bisa mengunci aplikasi, jadi hasilnya disimpan dulu.
  Future<void> _set(int? minutes) async {
    try {
      final service = BillNotificationService.instance;
      if (minutes != null &&
          !await service.hasPermission() &&
          !await service.requestPermission()) {
        throw StateError('Izin notifikasi belum diberikan.');
      }
      await service.setDailyReminder(minutes);
      if (mounted) setState(() => _minutes = minutes);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Pengingat gagal diatur: $e')));
      }
    }
  }

  Future<void> _pickTime() async {
    final current = _minutes ?? 20 * 60;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current ~/ 60, minute: current % 60),
    );
    if (picked != null) await _set(picked.hour * 60 + picked.minute);
  }

  @override
  Widget build(BuildContext context) {
    final minutes = _minutes;
    String two(int v) => v.toString().padLeft(2, '0');
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        leading: const _MenuIcon(Icons.notifications_active_rounded),
        title: const Text('Pengingat harian'),
        subtitle: Text(minutes == null
            ? 'Ingatkan saya mencatat pengeluaran.'
            : 'Setiap ${two(minutes ~/ 60)}.${two(minutes % 60)}. Ketuk untuk ubah jam.'),
        trailing: Switch(
          value: minutes != null,
          onChanged: (on) => _set(on ? 20 * 60 : null),
        ),
        onTap: _pickTime,
      ),
    );
  }
}
