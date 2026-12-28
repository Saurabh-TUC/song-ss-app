import 'package:material_ui/material_ui.dart';

/// Design tokens and Material 3 themes for Song.ss.
/// Crafted around a warm studio-obsidian dark palette paired with
/// an emerald-teal primary accent (avoiding generic purple-on-dark themes).
class SongSsTheme {
  static const Color primaryEmerald = Color(0xFF10B981);
  static const Color warmAmber = Color(0xFFF59E0B);

  static const Color darkBg = Color(0xFF0B1010);
  static const Color darkSurface = Color(0xFF131B1B);
  static const Color darkCard = Color(0xFF182222);
  static const Color darkBorder = Color(0xFF243333);

  static const Color lightBg = Color(0xFFF6F8F7);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightBorder = Color(0xFFDCE4E1);

  static ThemeData darkTheme() {
    const scheme = ColorScheme.dark(
      primary: primaryEmerald,
      onPrimary: Color(0xFF042218),
      secondary: warmAmber,
      onSecondary: Color(0xFF261600),
      surface: darkSurface,
      onSurface: Color(0xFFEBF2F0),
      surfaceContainerHighest: darkCard,
      outline: darkBorder,
      outlineVariant: Color(0xFF1E2B2B),
      error: Color(0xFFF87171),
    );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: darkBg,
      cardTheme: CardThemeData(
        color: darkCard,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: darkBorder),
        ),
      ),
      dividerTheme: const DividerThemeData(color: darkBorder, thickness: 1),
      sliderTheme: SliderThemeData(
        trackHeight: 4,
        activeTrackColor: primaryEmerald,
        inactiveTrackColor: Colors.white24,
        thumbColor: primaryEmerald,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
        overlayColor: primaryEmerald.withValues(alpha: 0.2),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF203030),
        contentTextStyle: const TextStyle(color: Color(0xFFEBF2F0)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: darkSurface.withValues(alpha: 0.94),
        indicatorColor: primaryEmerald.withValues(alpha: 0.16),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? primaryEmerald : const Color(0xFF8EA19E),
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? primaryEmerald : const Color(0xFF8EA19E),
          );
        }),
      ),
    );
  }

  static ThemeData lightTheme() {
    const scheme = ColorScheme.light(
      primary: Color(0xFF059669),
      onPrimary: Colors.white,
      secondary: Color(0xFFD97706),
      onSecondary: Colors.white,
      surface: lightBg,
      onSurface: Color(0xFF10201C),
      surfaceContainerHighest: lightCard,
      outline: lightBorder,
      outlineVariant: Color(0xFFE5ECE9),
      error: Color(0xFFDC2626),
    );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: scheme,
      scaffoldBackgroundColor: lightBg,
      cardTheme: CardThemeData(
        color: lightCard,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: lightBorder),
        ),
      ),
      dividerTheme: const DividerThemeData(color: lightBorder, thickness: 1),
      sliderTheme: SliderThemeData(
        trackHeight: 4,
        activeTrackColor: const Color(0xFF059669),
        inactiveTrackColor: Colors.black12,
        thumbColor: const Color(0xFF059669),
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
        overlayColor: const Color(0xFF059669).withValues(alpha: 0.16),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF10201C),
        contentTextStyle: const TextStyle(color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: lightCard.withValues(alpha: 0.96),
        indicatorColor: const Color(0xFF059669).withValues(alpha: 0.14),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? const Color(0xFF059669) : const Color(0xFF5A6E69),
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? const Color(0xFF059669) : const Color(0xFF5A6E69),
          );
        }),
      ),
    );
  }
}
