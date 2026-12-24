import 'package:material_ui/material_ui.dart';

/// Tema FinTrack: krem gading, hijau zamrud, sedikit emas, angka berhuruf serif.
abstract final class AppTheme {
  static const ink = Color(0xFF1F2A24);
  static const muted = Color(0xFF6B665B);
  static const cream = Color(0xFFF4EDDF);
  static const ivory = Color(0xFFFFFCF5);
  static const line = Color(0x2E1F6B52);
  static const gold = Color(0xFFA67C2E);
  static const emerald = Color(0xFF1F6B52);
  static const serif = 'CormorantGaramond';

  /// Huruf serif untuk judul dan nominal besar.
  static TextStyle display(double size, {Color color = ink}) => TextStyle(
      fontFamily: serif, fontSize: size, fontWeight: FontWeight.w700, color: color, height: 1.1);

  /// Latar sorotan (layar PIN dan kartu penting). Teksnya putih.
  static LinearGradient get cardGradient =>
      LinearGradient(colors: [seed, Color.lerp(seed, Colors.black, 0.45)!]);

  /// Pilihan warna aksen; indeks pertama adalah warna bawaan.
  static const palette = <(String, Color)>[
    ('Zamrud', emerald),
    ('Biru laut', Color(0xFF1F4E79)),
    ('Anggur', Color(0xFF7A2E4A)),
    ('Ungu', Color(0xFF5B3A8C)),
    ('Tembaga', Color(0xFF9A4F24)),
    ('Emas tua', Color(0xFF7A5B1E)),
  ];

  /// Warna tema yang sedang dipakai.
  static Color seed = emerald;
  static const income = Color(0xFF2F7D4F);
  static const expense = Color(0xFFA83E2F);

  static ThemeData light(Color seed) => _build(seed);
  static ThemeData dark(Color seed) => _build(seed);

  static ThemeData _build(Color seed) {
    const brightness = Brightness.light;
    const surface = ivory;
    const background = cream;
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
        elevation: 0,
        color: surface,
        surfaceTintColor: Colors.transparent,
        margin: const EdgeInsets.only(bottom: 10),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(22)),
          side: BorderSide(color: outline),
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
