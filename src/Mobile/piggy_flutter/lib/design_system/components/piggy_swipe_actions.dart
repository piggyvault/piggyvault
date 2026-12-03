import 'package:flutter/semantics.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:piggy_flutter/design_system/tokens/piggy_tokens.dart';

/// An action revealed by swiping a [PiggySwipeActions] row.
@immutable
class PiggySwipeAction {
  const PiggySwipeAction({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.destructive = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final bool destructive;
}

/// Glass swipe actions for list rows.
///
/// The actions are also exposed as custom semantics actions so they stay
/// reachable without the swipe gesture.
class PiggySwipeActions extends StatelessWidget {
  const PiggySwipeActions({
    super.key,
    required this.child,
    this.leadingActions = const <PiggySwipeAction>[],
    this.trailingActions = const <PiggySwipeAction>[],
    this.enabled = true,
  });

  final Widget child;
  final List<PiggySwipeAction> leadingActions;
  final List<PiggySwipeAction> trailingActions;
  final bool enabled;

  GlassSwipeAction _toGlass(ColorScheme colors, PiggySwipeAction action) {
    return GlassSwipeAction(
      icon: Icon(action.icon),
      label: Text(action.label),
      onTap: action.onPressed,
      isDestructive: action.destructive,
      backgroundColor: action.destructive ? colors.error : colors.primary,
      foregroundColor: action.destructive ? colors.onError : colors.onPrimary,
      semanticLabel: action.label,
    );
  }

  @override
  Widget build(BuildContext context) {
    final PiggyTokens tokens = PiggyTokens.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;
    final List<PiggySwipeAction> actions = <PiggySwipeAction>[
      ...leadingActions,
      ...trailingActions,
    ];
    final bool active = enabled && actions.isNotEmpty;

    return Semantics(
      customSemanticsActions: active
          ? <CustomSemanticsAction, VoidCallback>{
              for (final PiggySwipeAction action in actions)
                CustomSemanticsAction(label: action.label): action.onPressed,
            }
          : null,
      child: GlassSwipeActions(
        enabled: active,
        // Actions need a deliberate tap; destructive ones confirm first.
        allowsFullSwipe: false,
        backgroundColor: tokens.surfaceMuted,
        leadingActions: <GlassSwipeAction>[
          for (final PiggySwipeAction action in leadingActions)
            _toGlass(colors, action),
        ],
        trailingActions: <GlassSwipeAction>[
          for (final PiggySwipeAction action in trailingActions)
            _toGlass(colors, action),
        ],
        child: Material(color: tokens.surface, child: child),
      ),
    );
  }
}
