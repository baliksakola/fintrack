import 'package:material_ui/material_ui.dart';

/// Tema FinTrack: merah muda pastel bersama Pipo, si sugar glider.
abstract final class AppTheme {
  /// Diatur oleh aplikasi sebelum membangun tema.
  static bool isDark = false;

  static Color get ink =>
      isDark ? const Color(0xFFF4ECF0) : const Color(0xFF14213D);
  static Color get muted =>
      isDark ? const Color(0xFFB9AAB2) : const Color(0xFF5A6480);
  static Color get line =>
      isDark ? const Color(0x29FFFFFF) : const Color(0x1F14213D);
  static Color get surface => isDark
      ? (seed == accent
          ? const Color(0xFF2A1F27)
          : Color.lerp(const Color(0xFF1E1E1E), seed, 0.14)!)
      : Colors.white;

  static const amber = Color(0xFFD97706);
  static const blue = Color(0xFF1455C0);
  static Color get income =>
      isDark ? const Color(0xFF6FD3A5) : const Color(0xFF0F7A43);
  static Color get expense =>
      isDark ? const Color(0xFFFF9DA2) : const Color(0xFFB4232F);

  /// Warna bawaan dan latar halaman tema Pipo.
  static const accent = Color(0xFFC2406F);
  /// Latar mengikuti warna tema; warna bawaan tetap merah muda pastel.
  static Color get background {
    if (seed == accent) {
      return isDark ? const Color(0xFF191217) : const Color(0xFFFDEEF4);
    }
    return isDark
        ? Color.lerp(const Color(0xFF121212), seed, 0.1)!
        : Color.lerp(Colors.white, seed, 0.09)!;
  }

  /// Latar kepala halaman; teksnya putih di kedua mode.
  static Color get header {
    if (isDark) return Color.lerp(seed, Colors.black, 0.35)!;
    // Sedikit lebih kalem dari warna tema agar tidak terlalu mencolok.
    final hsl = HSLColor.fromColor(seed);
    return hsl
        .withSaturation((hsl.saturation * 0.82).clamp(0.0, 1.0))
        .withLightness((hsl.lightness * 0.93).clamp(0.0, 1.0))
        .toColor();
  }
  static const radius = 20.0;

  /// Huruf tebal untuk judul dan nominal besar.
  static TextStyle display(double size, {Color? color}) => TextStyle(
      fontSize: size,
      fontWeight: FontWeight.w700,
      color: color ?? ink,
      fontFeatures: const [FontFeature.tabularFigures()],
      height: 1.2);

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
        ('Biru langit', Color(0xFF2F7FD1)),
        ('Hijau daun', Color(0xFF2E8B57)),
        ('Oranye', Color(0xFFD9742B)),
      ];

  /// Warna tema yang sedang dipakai.
  static Color seed = accent;

  static ThemeData light(Color seed) => _build(seed, false);
  static ThemeData dark(Color seed) => _build(seed, true);

  static ThemeData _build(Color seed, bool dark) {
    AppTheme.seed = seed;
    final brightness = dark ? Brightness.dark : Brightness.light;
    final previous = isDark;
    isDark = dark;
    final surface = AppTheme.surface;
    final outline = line;
    final primary = dark ? Color.lerp(seed, Colors.white, 0.4)! : seed;
    final onPrimary = dark ? const Color(0xFF2B0F1C) : Colors.white;
    final scheme = ColorScheme.fromSeed(seedColor: seed, brightness: brightness)
        .copyWith(
      primary: primary,
      onPrimary: onPrimary,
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

    final theme = ThemeData(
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
        margin: const EdgeInsets.only(bottom: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
          side: BorderSide(color: line),
        ),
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
          side: BorderSide(color: outline),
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
        foregroundColor: onPrimary,
        shape: const StadiumBorder(),
      ),
      chipTheme: ChipThemeData(
        shape: StadiumBorder(),
        side: BorderSide(color: outline),
      ),
    );
    isDark = previous;
    return theme;
  }
}
