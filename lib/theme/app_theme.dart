import 'package:material_ui/material_ui.dart';

/// Spotify-inspired obsidian design system for Song.ss v2.0.
/// Deep #0A0A0A canvas, borderless elevated charcoal surfaces, crisp white
/// typography, and signature #1DB954 emerald green accents.
class SongSsTheme {
  static const Color spotifyGreen = Color(0xFF1DB954);
  static const Color spotifyGreenBright = Color(0xFF1ED760);
  static const Color warmGold = Color(0xFFF59E0B);

  static const Color darkBg = Color(0xFF0A0A0A);
  static const Color darkSurface = Color(0xFF121212);
  static const Color darkCard = Color(0xFF1E1E1E);
  static const Color darkElevated = Color(0xFF282828);
  static const Color darkMutedText = Color(0xFFB3B3B3);
  static const Color darkBorder = Color(0xFF2A2A2A);

  static const Color lightBg = Color(0xFFF5F6F5);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightElevated = Color(0xFFEBEEEC);
  static const Color lightBorder = Color(0xFFDCE1DE);

  static ThemeData darkTheme() {
    const scheme = ColorScheme.dark(
      primary: spotifyGreen,
      onPrimary: Color(0xFF000000),
      secondary: spotifyGreenBright,
      onSecondary: Color(0xFF000000),
      secondaryContainer: darkElevated,
      onSecondaryContainer: Colors.white,
      surface: darkSurface,
      onSurface: Color(0xFFFFFFFF),
      surfaceContainerHighest: darkCard,
      outline: darkBorder,
      outlineVariant: Color(0xFF232323),
      error: Color(0xFFEF4444),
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
          borderRadius: BorderRadius.circular(14),
        ),
      ),
      dividerTheme: const DividerThemeData(color: Color(0xFF242424), thickness: 1),
      chipTheme: ChipThemeData(
        backgroundColor: darkElevated,
        selectedColor: spotifyGreen,
        labelStyle: const TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
        secondaryLabelStyle: const TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          color: Colors.black,
        ),
        side: BorderSide.none,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      ),
      sliderTheme: SliderThemeData(
        trackHeight: 3.5,
        activeTrackColor: Colors.white,
        inactiveTrackColor: Colors.white24,
        thumbColor: Colors.white,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
        overlayColor: spotifyGreen.withValues(alpha: 0.24),
        activeTickMarkColor: Colors.transparent,
        inactiveTickMarkColor: Colors.transparent,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF282828),
        contentTextStyle: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Color(0xFF1A1A1A),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 64,
        backgroundColor: const Color(0xFF0A0A0A).withValues(alpha: 0.96),
        surfaceTintColor: Colors.transparent,
        indicatorColor: Colors.transparent,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 11,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? Colors.white : darkMutedText,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 24,
            color: selected ? Colors.white : darkMutedText,
          );
        }),
      ),
    );
  }

  static ThemeData lightTheme() {
    const scheme = ColorScheme.light(
      primary: Color(0xFF15803D),
      onPrimary: Colors.white,
      secondary: Color(0xFFD97706),
      onSecondary: Colors.white,
      surface: lightBg,
      onSurface: Color(0xFF111111),
      surfaceContainerHighest: lightCard,
      outline: lightBorder,
      outlineVariant: Color(0xFFE5EAE7),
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
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: lightBorder),
        ),
      ),
      dividerTheme: const DividerThemeData(color: lightBorder, thickness: 1),
      chipTheme: ChipThemeData(
        backgroundColor: lightElevated,
        selectedColor: const Color(0xFF15803D),
        labelStyle: const TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: Color(0xFF111111),
        ),
        secondaryLabelStyle: const TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
        side: BorderSide.none,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      ),
      sliderTheme: SliderThemeData(
        trackHeight: 3.5,
        activeTrackColor: const Color(0xFF15803D),
        inactiveTrackColor: Colors.black12,
        thumbColor: const Color(0xFF15803D),
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
        overlayColor: const Color(0xFF15803D).withValues(alpha: 0.16),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF141414),
        contentTextStyle: const TextStyle(color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 64,
        backgroundColor: lightCard.withValues(alpha: 0.96),
        surfaceTintColor: Colors.transparent,
        indicatorColor: Colors.transparent,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 11,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? const Color(0xFF15803D) : const Color(0xFF666666),
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 24,
            color: selected ? const Color(0xFF15803D) : const Color(0xFF666666),
          );
        }),
      ),
    );
  }
}
