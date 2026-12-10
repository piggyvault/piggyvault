import 'package:flutter_animate/flutter_animate.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:material_ui/material_ui.dart';

/// Restrained staggered entrance (fade and a short rise) for page sections.
///
/// [index] is the position of the section on the page; only the first
/// [maxStaggered] positions are delayed. Renders [child] unchanged when the
/// platform or the glass accessibility scope requests reduced motion.
class PiggyEntrance extends StatelessWidget {
  const PiggyEntrance({super.key, required this.child, this.index = 0});

  final Widget child;
  final int index;

  static const int maxStaggered = 6;
  static const Duration duration = Duration(milliseconds: 280);
  static const Duration stagger = Duration(milliseconds: 50);

  /// Whether entrance motion should be skipped in [context].
  static bool reduceMotionOf(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context) ||
      (GlassAccessibilityData.maybeOf(context)?.reduceMotion ?? false);

  @override
  Widget build(BuildContext context) {
    if (reduceMotionOf(context)) {
      return child;
    }
    final int step = index.clamp(0, maxStaggered);
    return child
        .animate(delay: stagger * step)
        .fadeIn(duration: duration, curve: Curves.easeOutCubic)
        .slideY(
          begin: 0.04,
          end: 0,
          duration: duration,
          curve: Curves.easeOutCubic,
        );
  }
}
