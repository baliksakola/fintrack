import 'package:flutter_test/flutter_test.dart';
import 'package:fintrack/core/finance/category_summary.dart';

void main() {
  test('change label compares with the previous month', () {
    expect(changeLabel(120, 100), 'Naik 20% dari bulan lalu');
    expect(changeLabel(50, 100), 'Turun 50% dari bulan lalu');
    expect(changeLabel(100, 100), 'Sama seperti bulan lalu');
    expect(changeLabel(100, 0), 'Belum ada di bulan lalu');
  });
}
