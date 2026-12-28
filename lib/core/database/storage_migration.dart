import 'dart:io';

import 'package:path/path.dart' as p;

/// Memindahkan database dan foto struk ke folder tersembunyi. Dipakai di iPhone
/// karena folder Documents terlihat di aplikasi File. Tidak menghapus atau
/// menimpa apa pun; aman diulang jika terputus di tengah jalan.
Future<void> moveDataFolder(Directory from, Directory to) async {
  await to.create(recursive: true);

  final receipts = Directory(p.join(from.path, 'receipts'));
  final newReceipts = Directory(p.join(to.path, 'receipts'));
  if (await receipts.exists() && !await newReceipts.exists()) {
    await receipts.rename(newReceipts.path);
  }

  const name = 'fintrack.sqlite';
  if (await File(p.join(to.path, name)).exists() ||
      !await File(p.join(from.path, name)).exists()) {
    return;
  }
  // Berkas utama dipindah terakhir, agar pemindahan yang terputus diulang.
  for (final suffix in ['-wal', '-shm', '']) {
    final file = File(p.join(from.path, '$name$suffix'));
    if (await file.exists()) await file.rename(p.join(to.path, '$name$suffix'));
  }
}
