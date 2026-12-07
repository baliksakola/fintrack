import 'dart:io';
import 'dart:typed_data';

/// Foto struk disimpan sebagai `<idTransaksi>.jpg` di folder aplikasi.
class ReceiptStore {
  ReceiptStore(this.directory);
  final Directory directory;

  static final _safeId = RegExp(r'^[A-Za-z0-9_-]+$');

  File fileFor(String transactionId) {
    // ID dari file backup tidak boleh keluar dari folder struk.
    if (!_safeId.hasMatch(transactionId)) {
      throw const FormatException('ID struk tidak valid.');
    }
    return File('${directory.path}/$transactionId.jpg');
  }

  Future<void> save(String transactionId, Uint8List bytes) async {
    await directory.create(recursive: true);
    await fileFor(transactionId).writeAsBytes(bytes, flush: true);
  }

  Future<Uint8List?> read(String transactionId) async {
    final file = fileFor(transactionId);
    return await file.exists() ? file.readAsBytes() : null;
  }

  Future<void> delete(String transactionId) async {
    final file = fileFor(transactionId);
    if (await file.exists()) await file.delete();
  }

  Future<void> replaceAll(Map<String, Uint8List> receipts) async {
    if (await directory.exists()) await directory.delete(recursive: true);
    for (final entry in receipts.entries) {
      await save(entry.key, entry.value);
    }
  }
}
