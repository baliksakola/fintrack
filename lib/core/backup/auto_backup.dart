import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:saf_stream/saf_stream.dart';
import 'package:saf_util/saf_util.dart';

import '../database/app_database.dart';
import '../privacy/app_preferences.dart';
import 'backup_crypto.dart';

const _prefix = 'fintrack-otomatis-';
const _extension = '.ftbackup';

String autoBackupName(DateTime time) {
  String two(int v) => v.toString().padLeft(2, '0');
  return '$_prefix${time.year}${two(time.month)}${two(time.day)}-'
      '${two(time.hour)}${two(time.minute)}${two(time.second)}$_extension';
}

/// true jika belum ada backup otomatis pada hari kalender [now].
bool autoBackupDue(DateTime? last, DateTime now) =>
    last == null ||
    last.year != now.year ||
    last.month != now.month ||
    last.day != now.day;

/// Nama backup otomatis lama yang boleh dihapus. File lain tidak disentuh.
List<String> backupsToDelete(Iterable<String> names, {int keep = 7}) {
  final own = names
      .where((n) => n.startsWith(_prefix) && n.endsWith(_extension))
      .toList()
    ..sort((a, b) => b.compareTo(a));
  return own.skip(keep).toList();
}

/// Backup terenkripsi sekali sehari saat aplikasi dibuka: ke folder pilihan
/// pengguna, atau di iPhone ke folder aplikasi yang terlihat di aplikasi File.
abstract final class AutoBackup {
  static const _storage = FlutterSecureStorage();
  static const _folderKey = 'auto_backup_folder';
  static const _passwordKey = 'auto_backup_password';
  static const _lastKey = 'auto_backup_last';

  /// Keterangan status untuk menu; null berarti belum aktif.
  static final status = ValueNotifier<String?>(null);
  static bool _running = false;

  static Future<void> loadStatus() async {
    try {
      if (await _storage.read(key: _folderKey) == null) {
        status.value = null;
        return;
      }
      final last = DateTime.tryParse(await _storage.read(key: _lastKey) ?? '');
      status.value = last == null
          ? 'Aktif, belum ada backup.'
          : 'Aktif. Terakhir ${last.day}/${last.month}/${last.year}.';
    } catch (e) {
      debugPrint('Status backup otomatis tidak dapat dibaca: $e');
    }
  }

  static bool get _isIOS => defaultTargetPlatform == TargetPlatform.iOS;

  static Future<Directory> _iosFolder() async => Directory(p.join(
      (await getApplicationDocumentsDirectory()).path, 'Backup FinTrack'));

  /// Membuka pemilih folder (kecuali di iPhone). Mengembalikan false jika dibatalkan.
  static Future<bool> enable(AppDatabase db, String password) async {
    var target = 'ios';
    if (!_isIOS) {
      final folder = await SafUtil()
          .pickDirectory(writePermission: true, persistablePermission: true);
      if (folder == null) return false;
      target = folder.uri;
    }
    await _storage.write(key: _folderKey, value: target);
    await _storage.write(key: _passwordKey, value: password);
    await _storage.delete(key: _lastKey);
    await runIfDue(db);
    return true;
  }

  static Future<void> disable() async {
    await _storage.delete(key: _folderKey);
    await _storage.delete(key: _passwordKey);
    await _storage.delete(key: _lastKey);
    status.value = null;
  }

  static Future<void> runIfDue(AppDatabase db) async {
    if (_running) return;
    _running = true;
    try {
      final folder = await _storage.read(key: _folderKey);
      final password = await _storage.read(key: _passwordKey);
      if (folder == null || password == null) return;
      final now = DateTime.now();
      final last = DateTime.tryParse(await _storage.read(key: _lastKey) ?? '');
      if (!autoBackupDue(last, now)) {
        await loadStatus();
        return;
      }
      final encrypted = await BackupCrypto.encrypt(
        plaintext: await db.exportBackupJson(),
        password: password,
      );
      if (_isIOS) {
        final directory = await _iosFolder();
        await directory.create(recursive: true);
        await File(p.join(directory.path, autoBackupName(now)))
            .writeAsString(encrypted, flush: true);
      } else {
        await SafStream().writeFileBytes(folder, autoBackupName(now),
            'application/octet-stream',
            Uint8List.fromList(utf8.encode(encrypted)));
      }
      await _storage.write(key: _lastKey, value: now.toIso8601String());
      // Salinan di iPhone ikut terhapus bersama aplikasi, jadi pengingat
      // untuk menyimpan backup di luar aplikasi tetap berjalan.
      if (!_isIOS) await AppPreferences.markBackupDone();
      await loadStatus();
      await _prune(folder);
    } catch (e) {
      debugPrint('Backup otomatis gagal: $e');
      status.value = 'Gagal menyimpan. Matikan lalu pilih folder lagi.';
    } finally {
      _running = false;
    }
  }

  static Future<void> _prune(String folder) async {
    try {
      if (_isIOS) {
        final files = await (await _iosFolder()).list().toList();
        final old =
            backupsToDelete(files.map((f) => p.basename(f.path))).toSet();
        for (final file in files.where((f) => old.contains(p.basename(f.path)))) {
          await file.delete();
        }
        return;
      }
      final files = await SafUtil().list(folder);
      final old = backupsToDelete(files.map((f) => f.name)).toSet();
      for (final file in files.where((f) => old.contains(f.name))) {
        await SafUtil().delete(file.uri, false);
      }
    } catch (e) {
      debugPrint('Backup lama tidak dapat dihapus: $e');
    }
  }
}
