import 'dart:ui' show ImageFilter;

import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:piggy_flutter/design_system/tokens/piggy_tokens.dart';

/// Internal translucent chrome background used behind app bars and toolbars.
///
/// Falls back to an opaque canvas when the glass accessibility scope (or the
/// platform) requests reduced transparency, so chrome stays readable.
class PiggyGlassSurface extends StatelessWidget {
  const PiggyGlassSurface({
    super.key,
    this.child,
    this.borderRadius = BorderRadius.zero,
    this.showBottomBorder = false,
  });

  final Widget? child;
  final BorderRadius borderRadius;
  final bool showBottomBorder;

  static bool reduceTransparency(BuildContext context) {
    return GlassAccessibilityData.maybeOf(context)?.reduceTransparency ??
        MediaQuery.highContrastOf(context);
  }

  @override
  Widget build(BuildContext context) {
    final PiggyTokens tokens = PiggyTokens.of(context);
    final bool opaque = reduceTransparency(context);
    final Widget decorated = DecoratedBox(
      decoration: BoxDecoration(
        color: opaque ? tokens.canvas : tokens.glassTint,
        borderRadius: borderRadius,
        border: showBottomBorder
            ? Border(bottom: BorderSide(color: tokens.glassBorder))
            : null,
      ),
      child: child ?? const SizedBox.expand(),
    );

    if (opaque) {
      return decorated;
    }

    return ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: decorated,
      ),
    );
  }
}
