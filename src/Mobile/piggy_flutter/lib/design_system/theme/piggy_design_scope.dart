import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:piggy_flutter/design_system/theme/piggy_theme.dart';

/// Applies the Piggy glass theme (matching the ambient Material brightness)
/// and the glass accessibility scope, which honours the platform's reduce
/// motion and reduce transparency / high contrast settings.
///
/// Place it below `MaterialApp` (e.g. in `MaterialApp.builder`) so overlays
/// pushed on the app navigator inherit it.
class PiggyDesignScope extends StatelessWidget {
  const PiggyDesignScope({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return GlassTheme(
      data: PiggyTheme.glass(Theme.of(context).brightness),
      child: GlassAccessibilityScope(child: child),
    );
  }
}
