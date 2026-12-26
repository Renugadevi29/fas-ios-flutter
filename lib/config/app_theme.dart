import 'package:material_ui/material_ui.dart';

/// FAS brand palette matching `/static/css/theme.css`
/// (Forest Green, Warm Sand / Ivory Cream & Antique Gold).
class FasTheme {
  FasTheme._();

  static const Color forestGreen = Color(0xFF0D3B35);
  static const Color forestGreenDark = Color(0xFF092E2A);
  static const Color warmSand = Color(0xFFE9D9B9);
  static const Color warmSandLight = Color(0xFFF2E6CF);
  static const Color ivoryCream = Color(0xFFFFF9EC);
  static const Color antiqueGold = Color(0xFFC89B55);
  static const Color mutedBurgundy = Color(0xFFA83D35);
  static const Color leafGreen = Color(0xFF496B50);
  static const Color mutedText = Color(0xFF5D675F);
  static const Color sandBorder = Color(0xFFD7C49D);

  static ThemeData get lightTheme {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: const ColorScheme.light(
        primary: forestGreen,
        onPrimary: ivoryCream,
        secondary: antiqueGold,
        onSecondary: forestGreenDark,
        surface: ivoryCream,
        onSurface: forestGreen,
        error: mutedBurgundy,
        onError: ivoryCream,
      ),
      scaffoldBackgroundColor: warmSand,
    );

    return base.copyWith(
      appBarTheme: const AppBarTheme(
        backgroundColor: forestGreen,
        foregroundColor: ivoryCream,
        elevation: 0,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: forestGreen,
        linearTrackColor: Color(0x1F0D3B35),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: forestGreenDark,
        contentTextStyle: const TextStyle(
          color: ivoryCream,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
