import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:piggy_flutter/design_system/tokens/piggy_tokens.dart';

/// The single theme source for the app.
abstract final class PiggyTheme {
  /// Brand seed color (Piggy teal).
  static const Color seedColor = Color(0xFF54D3C2);

  /// Font family declared in `pubspec.yaml`.
  static const String fontFamily = 'WorkSans';

  static ThemeData light() => _build(Brightness.light, PiggyTokens.light);

  static ThemeData dark() => _build(Brightness.dark, PiggyTokens.dark);

  /// Glass configuration matching the Piggy tokens. [brightness] pins the
  /// glass brightness to the active Material theme.
  static GlassThemeData glass(Brightness brightness) {
    return GlassThemeData(
      light: _glassVariant(
        GlassThemeVariant.ios27Light,
        GlassThemeSettings.ios27Light,
        PiggyTokens.light,
      ),
      dark: _glassVariant(
        GlassThemeVariant.ios27Dark,
        GlassThemeSettings.ios27Dark,
        PiggyTokens.dark,
      ),
      brightness: brightness,
    );
  }

  static GlassThemeVariant _glassVariant(
    GlassThemeVariant base,
    GlassThemeSettings fallbackSettings,
    PiggyTokens tokens,
  ) {
    final GlassThemeSettings settings = base.settings ?? fallbackSettings;
    return base.copyWith(
      settings: settings.copyWith(glassColor: tokens.glassTint),
      borderRadius: tokens.radii.card,
    );
  }

  static ThemeData _build(Brightness brightness, PiggyTokens tokens) {
    final ColorScheme colorScheme = ColorScheme.fromSeed(
      seedColor: seedColor,
      brightness: brightness,
    ).copyWith(surface: tokens.surface);

    final ThemeData base = ThemeData(
      colorScheme: colorScheme,
      brightness: brightness,
      fontFamily: fontFamily,
    );

    final RoundedRectangleBorder cardShape = RoundedRectangleBorder(
      borderRadius: tokens.radii.cardBorderRadius,
    );

    return base.copyWith(
      scaffoldBackgroundColor: tokens.canvas,
      canvasColor: tokens.canvas,
      cardTheme: CardThemeData(
        color: tokens.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: cardShape,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: tokens.canvas,
        foregroundColor: colorScheme.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      listTileTheme: ListTileThemeData(
        iconColor: colorScheme.onSurfaceVariant,
        textColor: colorScheme.onSurface,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: tokens.surfaceMuted,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(tokens.radii.card / 2),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(tokens.radii.card / 2),
          borderSide: BorderSide(color: colorScheme.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(tokens.radii.card / 2),
          borderSide: BorderSide(color: colorScheme.error),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: colorScheme.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: tokens.surface,
        shape: RoundedRectangleBorder(
          borderRadius: tokens.radii.sheetBorderRadius,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: tokens.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(tokens.radii.sheet),
          ),
        ),
      ),
      extensions: <ThemeExtension<dynamic>>[tokens],
    );
  }
}
