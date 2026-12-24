import 'package:material_ui/material_ui.dart';

/// Tema FinTrack: gaya permainan lawas, gelap, bergaris tegas, tanpa sudut bulat.
abstract final class AppTheme {
  static const navy = Color(0xFF10102A);
  static const panel = Color(0xFF1B1B3D);
  static const coin = Color(0xFFFFE14D);
  static const danger = Color(0xFFFF4D6D);
  static const energy = Color(0xFF3DDC97);
  static const xp = Color(0xFF4DB8FF);

  /// Latar sorotan, dipakai di semua halaman.
  static LinearGradient get cardGradient =>
      const LinearGradient(colors: [panel, navy]);
  static const blue = coin;

  /// Pilihan warna aksen; indeks pertama adalah warna bawaan.
  static const palette = <(String, Color)>[
    ('Kuning koin', coin),
    ('Merah muda', Color(0xFFFF7AC6)),
    ('Biru', xp),
    ('Hijau tosca', Color(0xFF2EE6D6)),
    ('Hijau', energy),
    ('Oranye', Color(0xFFFF9F1C)),
  ];

  /// Warna tema yang sedang dipakai.
  static Color seed = blue;
  static const income = energy;
  static const expense = danger;

  static ThemeData light(Color seed) => _build(seed);
  static ThemeData dark(Color seed) => _build(seed);

  static ThemeData _build(Color seed) {
    const brightness = Brightness.dark;
    const surface = panel;
    const background = navy;
    const outline = Color(0xFF8C8CC0);
    final primary = seed;
    final scheme = ColorScheme.fromSeed(seedColor: seed, brightness: brightness)
        .copyWith(
      primary: primary,
      onPrimary: navy,
      surface: surface,
      onSurface: Colors.white,
      outlineVariant: outline,
    );
    RoundedRectangleBorder rounded(double radius) =>
        RoundedRectangleBorder(borderRadius: BorderRadius.zero);
    OutlineInputBorder inputBorder(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: BorderSide(color: color, width: width),
        );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: 'monospace',
      fontFamilyFallback: const ['Courier'],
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
        shape: const RoundedRectangleBorder(
          side: BorderSide(color: outline, width: 2),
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
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: primary,
        foregroundColor: navy,
        shape: const RoundedRectangleBorder(),
      ),
      navigationBarTheme: NavigationBarThemeData(
        indicatorShape: const RoundedRectangleBorder(),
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
