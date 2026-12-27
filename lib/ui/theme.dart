import 'package:material_ui/material_ui.dart';

/// Matte-hardware obsidian palette inspired by LG's anodized Magic Remote.
class RemoteColors {
  static const Color background = Color(0xFF0C0E12);
  static const Color surface = Color(0xFF151820);
  static const Color surfaceElevated = Color(0xFF1D222D);
  static const Color keyCap = Color(0xFF212632);
  static const Color keyCapPressed = Color(0xFF2B3242);
  static const Color border = Color(0xFF2A303D);
  static const Color borderSubtle = Color(0xFF1E232E);

  static const Color textPrimary = Color(0xFFF2F4F8);
  static const Color textSecondary = Color(0xFF8C96A8);
  static const Color textMuted = Color(0xFF5D6678);

  static const Color lgAccent = Color(0xFFD92B4B);
  static const Color connected = Color(0xFF22C55E);
  static const Color pairing = Color(0xFFF59E0B);
  static const Color error = Color(0xFFEF4444);
}

ThemeData buildRemoteTheme() {
  final base = ThemeData.dark(useMaterial3: true);
  return base.copyWith(
    scaffoldBackgroundColor: RemoteColors.background,
    colorScheme: const ColorScheme.dark(
      primary: RemoteColors.lgAccent,
      secondary: RemoteColors.textPrimary,
      surface: RemoteColors.surface,
      error: RemoteColors.error,
      onPrimary: Colors.white,
      onSurface: RemoteColors.textPrimary,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: RemoteColors.background,
      foregroundColor: RemoteColors.textPrimary,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: RemoteColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: RemoteColors.textPrimary,
      inactiveTrackColor: RemoteColors.border,
      thumbColor: RemoteColors.textPrimary,
      overlayColor: RemoteColors.textPrimary.withValues(alpha: 0.14),
      trackHeight: 3,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return Colors.white;
        }
        return RemoteColors.textSecondary;
      }),
      trackColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return RemoteColors.lgAccent;
        }
        return RemoteColors.border;
      }),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: RemoteColors.background,
      hintStyle: const TextStyle(color: RemoteColors.textMuted),
      labelStyle: const TextStyle(color: RemoteColors.textSecondary),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: RemoteColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: RemoteColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: RemoteColors.textPrimary, width: 1.2),
      ),
    ),
  );
}
