import 'package:material_ui/material_ui.dart';
import 'package:piggy_flutter/design_system/components/piggy_buttons.dart';
import 'package:piggy_flutter/design_system/components/piggy_motion.dart';
import 'package:piggy_flutter/design_system/tokens/piggy_tokens.dart';
import 'package:skeletonizer/skeletonizer.dart';

class _PiggyMessageState extends StatelessWidget {
  const _PiggyMessageState({
    required this.icon,
    required this.iconColor,
    required this.title,
    this.message,
    this.action,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String? message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final PiggyTokens tokens = PiggyTokens.of(context);
    final ThemeData theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: EdgeInsets.all(tokens.spacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, size: 48, color: iconColor),
            SizedBox(height: tokens.spacing.l),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                color: theme.colorScheme.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (message != null) ...[
              SizedBox(height: tokens.spacing.s),
              Text(
                message!,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            if (action != null) ...[
              SizedBox(height: tokens.spacing.xl),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

/// Shown when a loaded collection has no items.
class PiggyEmptyState extends StatelessWidget {
  const PiggyEmptyState({
    super.key,
    required this.title,
    this.message,
    this.icon = Icons.inbox_outlined,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? message;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final String? label = actionLabel;
    final VoidCallback? callback = onAction;
    return _PiggyMessageState(
      icon: icon,
      iconColor: Theme.of(context).colorScheme.onSurfaceVariant,
      title: title,
      message: message,
      action: label != null && callback != null
          ? PiggyButton(
              onPressed: callback,
              label: label,
              style: PiggyButtonStyle.secondary,
              child: Text(label),
            )
          : null,
    );
  }
}

/// Shown when loading failed; [onRetry] should call the existing reload path.
class PiggyErrorState extends StatelessWidget {
  const PiggyErrorState({
    super.key,
    required this.onRetry,
    this.title = 'Something went wrong',
    this.message,
    this.retryLabel = 'Retry',
  });

  final VoidCallback onRetry;
  final String title;
  final String? message;
  final String retryLabel;

  @override
  Widget build(BuildContext context) {
    return _PiggyMessageState(
      icon: Icons.error_outline,
      iconColor: Theme.of(context).colorScheme.error,
      title: title,
      message: message,
      action: PiggyButton(
        onPressed: onRetry,
        label: retryLabel,
        icon: const Icon(Icons.refresh),
        child: Text(retryLabel),
      ),
    );
  }
}

/// Loading placeholder that renders [child] as skeleton bones while
/// [enabled]. Uses a static fill when reduced motion is requested.
class PiggySkeleton extends StatelessWidget {
  const PiggySkeleton({super.key, required this.child, this.enabled = true});

  final Widget child;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final PiggyTokens tokens = PiggyTokens.of(context);
    final bool reduceMotion = PiggyEntrance.reduceMotionOf(context);
    final PaintingEffect effect = reduceMotion
        ? SolidColorEffect(color: tokens.surfaceMuted)
        : ShimmerEffect(
            baseColor: tokens.surfaceMuted,
            highlightColor: tokens.surface,
          );
    return Semantics(
      label: enabled ? 'Loading' : null,
      child: Skeletonizer(enabled: enabled, effect: effect, child: child),
    );
  }
}
