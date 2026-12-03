import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:material_ui/material_ui.dart';

/// Hosts pinned navigation chrome above the app [Navigator] so bar items stay
/// in place while routes transition.
///
/// Install once around the router's child (e.g. in `MaterialApp.builder`).
class PiggyNavigationShell extends StatelessWidget {
  const PiggyNavigationShell({
    super.key,
    required this.child,
    this.enabled = true,
  });

  final Widget child;

  /// When false the shell is inert and screens render their chrome in-route.
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return GlassNavigationShell(enabled: enabled, child: child);
  }
}
