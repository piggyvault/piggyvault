import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:piggy_flutter/design_system/tokens/piggy_tokens.dart';

/// A destination shown in [PiggyNavBar].
@immutable
class PiggyNavDestination {
  const PiggyNavDestination({
    required this.icon,
    required this.label,
    this.selectedIcon,
  });

  final IconData icon;
  final IconData? selectedIcon;
  final String label;
}

/// App navigation chrome: a floating glass tab bar.
class PiggyNavBar extends StatelessWidget {
  const PiggyNavBar({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.onDestinationSelected,
  });

  final List<PiggyNavDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    return GlassTabBar.bottom(
      tabs: <GlassTab>[
        for (final PiggyNavDestination destination in destinations)
          GlassTab(
            icon: Icon(destination.icon),
            activeIcon: destination.selectedIcon == null
                ? null
                : Icon(destination.selectedIcon),
            label: destination.label,
            semanticLabel: destination.label,
          ),
      ],
      selectedIndex: selectedIndex,
      onTabSelected: onDestinationSelected,
      selectedIconColor: colorScheme.primary,
      selectedLabelColor: colorScheme.primary,
      unselectedIconColor: colorScheme.onSurfaceVariant,
      unselectedLabelColor: colorScheme.onSurfaceVariant,
    );
  }
}

/// Vertical counterpart of [PiggyNavBar]: a glass rail with the
/// [destinations] and a centred [PiggyAddButton].
///
/// The first half of the destinations is placed above the add button and the
/// rest below it. Each destination exposes a tooltip and a selected button
/// semantics node labelled with its [PiggyNavDestination.label].
class PiggyNavRail extends StatelessWidget {
  const PiggyNavRail({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.addTooltip,
    required this.onAddPressed,
    this.pill = false,
  });

  /// Width of the rail.
  static const double width = 64;

  /// Height of a single destination.
  static const double destinationHeight = 56;

  final List<PiggyNavDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final String addTooltip;
  final VoidCallback onAddPressed;

  /// Whether the rail uses fully rounded ends (floating rail) instead of the
  /// card radius.
  final bool pill;

  @override
  Widget build(BuildContext context) {
    final PiggyTokens tokens = PiggyTokens.of(context);
    final int split = (destinations.length + 1) ~/ 2;
    final double padding = tokens.spacing.s;

    return SizedBox(
      width: width,
      child: Stack(
        children: <Widget>[
          GlassContainer(
            shape: LiquidRoundedSuperellipse(
              borderRadius: pill ? width / 2 : tokens.radii.card,
            ),
            padding: EdgeInsets.symmetric(vertical: padding),
            child: Material(
              type: MaterialType.transparency,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  for (int i = 0; i < split; i++) _destination(context, i),
                  const SizedBox(width: width, height: width),
                  for (int i = split; i < destinations.length; i++)
                    _destination(context, i),
                ],
              ),
            ),
          ),
          Positioned(
            top: padding + destinationHeight * split,
            width: width,
            height: width,
            child: Center(
              child: PiggyAddButton(
                tooltip: addTooltip,
                onPressed: onAddPressed,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _destination(BuildContext context, int index) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final PiggyNavDestination destination = destinations[index];
    final bool selected = index == selectedIndex;
    final IconData icon = selected
        ? destination.selectedIcon ?? destination.icon
        : destination.icon;

    return Tooltip(
      message: destination.label,
      child: Semantics(
        button: true,
        selected: selected,
        label: destination.label,
        child: InkResponse(
          onTap: () => onDestinationSelected(index),
          child: SizedBox(
            width: width,
            height: destinationHeight,
            child: Center(
              child: Icon(
                icon,
                color: selected
                    ? colorScheme.primary
                    : colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Contextual create action rendered as a circular glass button.
class PiggyAddButton extends StatelessWidget {
  const PiggyAddButton({
    super.key,
    required this.tooltip,
    required this.onPressed,
    this.icon = CupertinoIcons.add,
  });

  final String tooltip;
  final VoidCallback onPressed;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: GlassIconButton(
        icon: Icon(icon),
        iconSize: 28,
        iconColor: Theme.of(context).colorScheme.onSurface,
        onPressed: onPressed,
        semanticLabel: tooltip,
        size: 56,
        useOwnLayer: true,
      ),
    );
  }
}
