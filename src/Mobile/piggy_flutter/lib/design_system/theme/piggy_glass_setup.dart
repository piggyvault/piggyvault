import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:material_ui/material_ui.dart';

/// App-level glass bootstrap so code outside `lib/design_system/` never
/// imports `liquid_glass_widgets` directly.
abstract final class PiggyGlassSetup {
  /// Preloads and warms up the glass shaders; call before `runApp`.
  static Future<void> initialize() => LiquidGlassWidgets.initialize();

  /// Wraps the app root with the glass configuration.
  ///
  /// Enables the library's adaptive quality scope, which benchmarks raster
  /// times after start-up and lowers (or restores) the global glass quality
  /// ceiling on slower devices. System reduce-motion / reduce-transparency
  /// settings are honoured, and the glass brightness follows the Material
  /// theme.
  static Widget wrap({required Widget child}) {
    return LiquidGlassWidgets.wrap(
      adaptiveQuality: true,
      brightnessResolver: Theme.maybeBrightnessOf,
      child: child,
    );
  }
}
