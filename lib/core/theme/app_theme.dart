import 'package:material_ui/material_ui.dart';

class AppTheme {
  AppTheme._();

  static const Color _brandSeed = Color(0xFF0F766E);

  /// Creates the light theme used by the app.
  static ThemeData get light => ThemeData(
    useMaterial3: true,

    colorScheme: ColorScheme.fromSeed(
      seedColor: _brandSeed,

      brightness: Brightness.light,
    ),

    scaffoldBackgroundColor: const Color(0xFFF8FAFC),

    cardTheme: CardThemeData(
      color: Colors.white,

      elevation: 0,

      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),

        side: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
    ),
  );

  /// Creates the dark theme used by the app.
  static ThemeData get dark => ThemeData(
    useMaterial3: true,

    colorScheme: ColorScheme.fromSeed(
      seedColor: _brandSeed,

      brightness: Brightness.dark,
    ),

    scaffoldBackgroundColor: const Color(0xFF0F172A),

    cardTheme: CardThemeData(
      color: const Color(0xFF1E293B),

      elevation: 0,

      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),

        side: const BorderSide(color: Color(0xFF334155)),
      ),
    ),
  );
}
