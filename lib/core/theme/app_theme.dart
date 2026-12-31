import 'package:material_ui/material_ui.dart';

class AppTheme {
  AppTheme._();

  static const Color _brandSeed = Color(0xFF0F766E);

  /// Cached light theme so MaterialApp never rebuilds fresh ThemeData unnecessarily.
  static final ThemeData light = _buildTheme(
    brightness: Brightness.light,
    scaffoldBackground: const Color(0xFFF8FAFC),
    cardBackground: Colors.white,
    cardBorder: const Color(0xFFE2E8F0),
  );

  /// Cached dark theme with matched high-contrast surface and text tokens.
  static final ThemeData dark = _buildTheme(
    brightness: Brightness.dark,
    scaffoldBackground: const Color(0xFF0F172A),
    cardBackground: const Color(0xFF1E293B),
    cardBorder: const Color(0xFF334155),
  );

  /// Shared builder ensuring textTheme and ListTile colors always stay synced with ColorScheme.
  static ThemeData _buildTheme({
    required Brightness brightness,
    required Color scaffoldBackground,
    required Color cardBackground,
    required Color cardBorder,
  }) {
    final ColorScheme colorScheme = ColorScheme.fromSeed(
      seedColor: _brandSeed,
      brightness: brightness,
    );

    final ThemeData base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
    );

    return base.copyWith(
      scaffoldBackgroundColor: scaffoldBackground,
      textTheme: base.textTheme.apply(
        bodyColor: colorScheme.onSurface,
        displayColor: colorScheme.onSurface,
      ),
      listTileTheme: ListTileThemeData(
        textColor: colorScheme.onSurface,
        iconColor: colorScheme.onSurfaceVariant,
      ),
      cardTheme: CardThemeData(
        color: cardBackground,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: cardBorder),
        ),
      ),
    );
  }
}