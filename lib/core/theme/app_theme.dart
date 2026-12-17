import 'package:material_ui/material_ui.dart';

/// Tema FinTrack: gaya kartu bank, biru nila.
abstract final class AppTheme {
  static const navy = Color(0xFF312E81);
  /// Latar sorotan bergaya kartu bank, dipakai di semua halaman.
  static LinearGradient get cardGradient => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [seed, const Color(0xFF111827)],
  );
  static const blue = Color(0xFF4F46E5);

  /// Pilihan warna tema; indeks pertama adalah warna bawaan.
  static const palette = <(String, Color)>[
    ('Nila', Color(0xFF4F46E5)),
    ('Merah muda', Color(0xFFDB2777)),
    ('Biru', Color(0xFF1D4ED8)),
    ('Hijau tosca', Color(0xFF0F766E)),
    ('Hijau', Color(0xFF15803D)),
    ('Oranye', Color(0xFFC2410C)),
  ];

  /// Warna tema yang sedang dipakai.
  static Color seed = blue;
  static const income = Color(0xFF0B6B45);
  static const expense = Color(0xFFA82C33);

  static ThemeData light(Color seed) => _build(Brightness.light, seed);
  static ThemeData dark(Color seed) => _build(Brightness.dark, seed);

  static ThemeData _build(Brightness brightness, Color seed) {
    final isDark = brightness == Brightness.dark;
    final surface = isDark ? const Color(0xFF1A2133) : Colors.white;
    final background = isDark ? const Color(0xFF0F1422) : const Color(0xFFEEF2F7);
    final outline = isDark ? const Color(0xFF2C3650) : const Color(0xFFE2E8F0);
    final hsl = HSLColor.fromColor(seed);
    final primary = isDark ? hsl.withLightness(0.8).toColor() : seed;
    final onPrimaryDark = hsl.withLightness(0.2).toColor();
    final scheme = ColorScheme.fromSeed(seedColor: seed, brightness: brightness)
        .copyWith(
      primary: primary,
      onPrimary: isDark ? onPrimaryDark : Colors.white,
      surface: surface,
      outlineVariant: outline,
    );
    RoundedRectangleBorder rounded(double radius) =>
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius));
    OutlineInputBorder inputBorder(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: color, width: width),
        );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: 'PlusJakartaSans',
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      dividerTheme: DividerThemeData(space: 1, thickness: 1, color: outline),
      listTileTheme: const ListTileThemeData(
        minVerticalPadding: 8,
        horizontalTitleGap: 12,
      ),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: background,
        foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: surface,
        surfaceTintColor: Colors.transparent,
        margin: const EdgeInsets.only(bottom: 8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          // Mode terang cukup latar putih; mode gelap perlu garis tepi.
          side: isDark ? BorderSide(color: outline) : BorderSide.none,
        ),
      ),
      dialogTheme: DialogThemeData(
        elevation: 0,
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: rounded(20),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 48),
          shape: rounded(12),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(44, 44),
          shape: rounded(12),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(44, 44),
          shape: rounded(10),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        border: inputBorder(outline),
        enabledBorder: inputBorder(outline),
        focusedBorder: inputBorder(primary, 1.5),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 70,
        elevation: 0,
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: primary.withValues(alpha: 0.14),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith<IconThemeData>(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? primary
                : scheme.onSurfaceVariant,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith<TextStyle>(
          (states) => TextStyle(
            fontSize: 11,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
            color: states.contains(WidgetState.selected)
                ? primary
                : scheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
