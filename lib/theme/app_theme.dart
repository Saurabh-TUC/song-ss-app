import 'package:material_ui/material_ui.dart';

/// Refined Android-first design system for Song.ss v2.2 ("Midnight Velvet + Electric Mint").
/// Layered obsidian-slate surfaces replace flat charcoal for cleaner hierarchy,
/// higher contrast, calmer eye comfort, and a true flagship music app feel.
class SongSsTheme {
  static const Color primaryMint = Color(0xFF1ED760);
  static const Color primaryMintSoft = Color(0xFF1DB954);
  static const Color accentAmber = Color(0xFFF59E0B);

  // Dark — layered Midnight Velvet slate palette
  static const Color darkBg = Color(0xFF090B0E);
  static const Color darkSurface = Color(0xFF11151B);
  static const Color darkCard = Color(0xFF171C24);
  static const Color darkElevated = Color(0xFF212834);
  static const Color darkMutedText = Color(0xFF9AA5B4);
  static const Color darkBorder = Color(0xFF262F3D);

  // Light — clean studio mist palette
  static const Color lightBg = Color(0xFFF4F6F9);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightElevated = Color(0xFFE7ECF2);
  static const Color lightBorder = Color(0xFFD6DEE8);

  static ThemeData darkTheme() {
    const scheme = ColorScheme.dark(
      primary: primaryMint,
      onPrimary: Color(0xFF03170A),
      secondary: Color(0xFF38BDF8),
      onSecondary: Color(0xFF031824),
      secondaryContainer: darkElevated,
      onSecondaryContainer: Color(0xFFF4F7FA),
      surface: darkSurface,
      onSurface: Color(0xFFF4F7FA),
      surfaceContainerHighest: darkCard,
      outline: darkBorder,
      outlineVariant: Color(0xFF1F2631),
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
          side: BorderSide(color: darkBorder.withValues(alpha: 0.55), width: 0.8),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: darkBorder.withValues(alpha: 0.6),
        thickness: 0.8,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: darkElevated,
        selectedColor: primaryMint,
        labelStyle: const TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: Color(0xFFF4F7FA),
        ),
        secondaryLabelStyle: const TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w800,
          color: Color(0xFF03170A),
        ),
        side: BorderSide.none,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: darkBorder),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
        ),
      ),
      sliderTheme: SliderThemeData(
        trackHeight: 3.5,
        activeTrackColor: const Color(0xFFF4F7FA),
        inactiveTrackColor: Colors.white24,
        thumbColor: const Color(0xFFF4F7FA),
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
        overlayColor: primaryMint.withValues(alpha: 0.24),
        activeTickMarkColor: Colors.transparent,
        inactiveTickMarkColor: Colors.transparent,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF222A36),
        contentTextStyle: const TextStyle(
          color: Color(0xFFF4F7FA),
          fontWeight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Color(0xFF141922),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 64,
        backgroundColor: const Color(0xFF0C0F14),
        surfaceTintColor: Colors.transparent,
        indicatorColor: primaryMint.withValues(alpha: 0.16),
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 11,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
            color: selected ? primaryMint : darkMutedText,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 23,
            color: selected ? primaryMint : darkMutedText,
          );
        }),
      ),
    );
  }

  static ThemeData lightTheme() {
    const scheme = ColorScheme.light(
      primary: Color(0xFF0E9F4A),
      onPrimary: Colors.white,
      secondary: Color(0xFF0284C7),
      onSecondary: Colors.white,
      secondaryContainer: lightElevated,
      onSecondaryContainer: Color(0xFF0F172A),
      surface: lightBg,
      onSurface: Color(0xFF0F172A),
      surfaceContainerHighest: lightCard,
      outline: lightBorder,
      outlineVariant: Color(0xFFE4E9F0),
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
          side: const BorderSide(color: lightBorder, width: 0.9),
        ),
      ),
      dividerTheme: const DividerThemeData(color: lightBorder, thickness: 0.8),
      chipTheme: ChipThemeData(
        backgroundColor: lightElevated,
        selectedColor: const Color(0xFF0E9F4A),
        labelStyle: const TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: Color(0xFF0F172A),
        ),
        secondaryLabelStyle: const TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
        side: BorderSide.none,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: lightBorder),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
        ),
      ),
      sliderTheme: SliderThemeData(
        trackHeight: 3.5,
        activeTrackColor: const Color(0xFF0E9F4A),
        inactiveTrackColor: Colors.black12,
        thumbColor: const Color(0xFF0E9F4A),
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
        overlayColor: const Color(0xFF0E9F4A).withValues(alpha: 0.16),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF111827),
        contentTextStyle: const TextStyle(color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 64,
        backgroundColor: lightCard,
        surfaceTintColor: Colors.transparent,
        indicatorColor: const Color(0xFF0E9F4A).withValues(alpha: 0.14),
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 11,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
            color: selected ? const Color(0xFF0E9F4A) : const Color(0xFF64748B),
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 23,
            color: selected ? const Color(0xFF0E9F4A) : const Color(0xFF64748B),
          );
        }),
      ),
    );
  }
}
