/// Apakah transaksi cocok dengan [query]: keterangan, kategori, atau nominal
/// (boleh diketik dengan "Rp" dan titik, misalnya "Rp 25.000").
bool matchesTransaction(
    String query, String title, String? category, int amount) {
  final text = query.trim().toLowerCase();
  if (text.isEmpty) return true;
  if (title.toLowerCase().contains(text) ||
      (category ?? '').toLowerCase().contains(text)) {
    return true;
  }
  if (!RegExp(r'^(rp)?[\s\d.]+$').hasMatch(text)) return false;
  final digits = text.replaceAll(RegExp(r'\D'), '');
  return digits.isNotEmpty && '$amount'.contains(digits);
}
