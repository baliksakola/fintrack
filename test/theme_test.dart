import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fintrack/core/theme/app_theme.dart';

void main() {
  tearDown(() {
    AppTheme.seed = AppTheme.accent;
    AppTheme.isDark = false;
  });

  test('default theme keeps the pastel pink background', () {
    AppTheme.seed = AppTheme.accent;
    expect(AppTheme.background, const Color(0xFFFDEEF4));
    AppTheme.isDark = true;
    expect(AppTheme.background, const Color(0xFF191217));
  });

  test('page background follows the chosen theme colour', () {
    for (final dark in [false, true]) {
      AppTheme.isDark = dark;
      final backgrounds = {
        for (final (_, color) in AppTheme.palette) () {
          AppTheme.seed = color;
          return AppTheme.background;
        }(),
      };
      expect(backgrounds, hasLength(AppTheme.palette.length));
    }
  });
}
