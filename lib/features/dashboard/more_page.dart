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
  const _MorePage({required this.database});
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
      Text('Data dan laporan', style: Theme.of(context).textTheme.titleSmall?.copyWith(
        fontWeight: FontWeight.w700,
      )),
      const SizedBox(height: 8),
      Card(
        clipBehavior: Clip.antiAlias,
        child: Column(children: [
          ListTile(
            leading: const _MenuIcon(Icons.analytics_rounded),
            title: const Text('Laporan keuangan'),
            subtitle: const Text('Lihat dan ekspor laporan PDF atau Excel.'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _openReports(context, database),
          ),
          const Divider(height: 1, indent: 56),
          BackupSection(database: database),
        ]),
      ),
    ],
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
        type: FileType.custom,
        allowedExtensions: ['ftbackup'],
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
