import 'package:material_ui/material_ui.dart';

/// Tema FinTrack: dunia balok, cerah, tombol dan kartu seperti balok mainan.
abstract final class AppTheme {
  static const ink = Color(0xFF1B1B1F);
  static const sky = Color(0xFFCDEBFF);
  static const coin = Color(0xFFFFD21E);
  static const grass = Color(0xFF3FBF4A);
  static const danger = Color(0xFFE5484D);
  static const xp = Color(0xFF7C3AED);
  static const blue = Color(0xFF1A52C4);

  /// Latar sorotan, dipakai di semua halaman. Teksnya putih.
  static LinearGradient get cardGradient => LinearGradient(colors: [seed, ink]);

  /// Pilihan warna aksen; indeks pertama adalah warna bawaan.
  static const palette = <(String, Color)>[
    ('Biru balok', blue),
    ('Merah muda', Color(0xFFBE185D)),
    ('Ungu', Color(0xFF6D28D9)),
    ('Hijau tosca', Color(0xFF0F766E)),
    ('Hijau', Color(0xFF15803D)),
    ('Oranye', Color(0xFFB45309)),
  ];

  /// Warna tema yang sedang dipakai.
  static Color seed = blue;
  static const income = Color(0xFF0B6B2E);
  static const expense = Color(0xFFB4172F);

  static ThemeData light(Color seed) => _build(seed);
  static ThemeData dark(Color seed) => _build(seed);

  static ThemeData _build(Color seed) {
    const brightness = Brightness.light;
    const surface = Colors.white;
    const background = sky;
    const outline = Color(0xFF9DB7CC);
    final primary = seed;
    final scheme = ColorScheme.fromSeed(seedColor: seed, brightness: brightness)
        .copyWith(
      primary: primary,
      onPrimary: Colors.white,
      surface: surface,
      onSurface: ink,
      outlineVariant: outline,
    );
    RoundedRectangleBorder rounded(double radius) =>
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius));
    OutlineInputBorder inputBorder(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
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
        elevation: 4,
        shadowColor: Colors.black54,
        color: surface,
        surfaceTintColor: Colors.transparent,
        margin: const EdgeInsets.only(bottom: 8),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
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
          elevation: 4,
          shadowColor: Colors.black,
          shape: rounded(10),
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
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        shape: rounded(12),
      ),
      navigationBarTheme: NavigationBarThemeData(
        indicatorShape: rounded(10),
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
