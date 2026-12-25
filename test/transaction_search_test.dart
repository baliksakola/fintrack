import 'package:fintrack/core/finance/transaction_search.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('cari keterangan, kategori, atau nominal', () {
    bool match(String q) =>
        matchesTransaction(q, 'Makan siang', 'Makanan', 25000);
    expect(match(''), isTrue);
    expect(match('siang'), isTrue);
    expect(match('makanan'), isTrue);
    expect(match('Rp 25.000'), isTrue);
    expect(match('250'), isTrue);
    expect(match('99'), isFalse);
    expect(match('siang 25'), isFalse);
  });
}
