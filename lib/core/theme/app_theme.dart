import 'package:material_ui/material_ui.dart';

/// Tema FinTrack: merah muda pastel bersama Pipo, si sugar glider.
abstract final class AppTheme {
  static const ink = Color(0xFF14213D);
  static const muted = Color(0xFF66708A);
  static const line = Color(0x1F14213D);
  static const amber = Color(0xFFD97706);
  static const blue = Color(0xFF1455C0);
  static const income = Color(0xFF0F7A43);
  static const expense = Color(0xFFB4232F);

  /// Warna bawaan dan latar halaman tema Pipo.
  static const accent = Color(0xFFC2406F);
  static const background = Color(0xFFFDEEF4);
  static const radius = 22.0;

  /// Huruf tebal untuk judul dan nominal besar.
  static TextStyle display(double size, {Color color = ink}) => TextStyle(
      fontSize: size, fontWeight: FontWeight.w800, color: color, height: 1.2);

  /// Latar sorotan (kartu penting). Teksnya putih.
  static LinearGradient get cardGradient =>
      LinearGradient(colors: [seed, Color.lerp(seed, Colors.black, 0.4)!]);

  /// Pilihan warna aksen; indeks pertama adalah warna bawaan.
  static const palette = <(String, Color)>[
        ('Bawaan', accent),
        ('Biru laut', Color(0xFF1F4E79)),
        ('Merah anggur', Color(0xFF8A2846)),
        ('Ungu', Color(0xFF5B3A8C)),
        ('Hijau tosca', Color(0xFF0F766E)),
        ('Tembaga', Color(0xFF9A4F24)),
      ];

  /// Warna tema yang sedang dipakai.
  static Color seed = accent;

  static ThemeData light(Color seed) => _build(seed);
  static ThemeData dark(Color seed) => _build(seed);

  static ThemeData _build(Color seed) {
    const brightness = Brightness.light;
    const surface = Colors.white;
    const outline = line;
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
          borderRadius: BorderRadius.circular(16),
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
        elevation: 1,
        shadowColor: ink.withValues(alpha: 0.35),
        color: surface,
        surfaceTintColor: Colors.transparent,
        margin: const EdgeInsets.only(bottom: 10),
        shape: rounded(radius),
      ),
      dialogTheme: DialogThemeData(
        elevation: 0,
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: rounded(28),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 48),
          elevation: 0,
          shape: const StadiumBorder(),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(44, 44),
          shape: const StadiumBorder(),
          side: const BorderSide(color: outline),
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
        shape: const StadiumBorder(),
      ),
      chipTheme: const ChipThemeData(
        shape: StadiumBorder(),
        side: BorderSide(color: outline),
      ),
    );
  }
}
