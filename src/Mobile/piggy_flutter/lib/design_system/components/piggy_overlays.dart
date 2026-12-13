import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:piggy_flutter/design_system/tokens/piggy_tokens.dart';

/// Glass bottom sheet with an optional title.
class PiggySheet extends StatelessWidget {
  const PiggySheet({
    super.key,
    this.title,
    required this.child,
    this.isExpanded = false,
  });

  final String? title;
  final Widget child;
  final bool isExpanded;

  /// Presents [builder] inside a [PiggySheet] and completes with the value the
  /// sheet is popped with.
  static Future<T?> show<T>({
    required BuildContext context,
    required WidgetBuilder builder,
    String? title,
    bool isDismissible = true,
    bool isExpanded = false,
    bool allowExpansion = true,
    double halfSize = 0.525,
  }) {
    return GlassModalSheet.show<T>(
      context: context,
      isDismissible: isDismissible,
      halfSize: halfSize,
      initialState: isExpanded ? GlassSheetState.full : GlassSheetState.half,
      detents: allowExpansion
          ? const <GlassSheetDetent>{
              GlassSheetDetent.medium,
              GlassSheetDetent.large,
            }
          : const <GlassSheetDetent>{GlassSheetDetent.medium},
      topBorderRadius: PiggyTokens.of(context).radii.sheet,
      builder: (BuildContext sheetContext) => PiggySheet(
        title: title,
        isExpanded: isExpanded,
        child: builder(sheetContext),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final PiggyTokens tokens = PiggyTokens.of(context);
    final ThemeData theme = Theme.of(context);
    return Material(
      type: MaterialType.transparency,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          tokens.spacing.l,
          tokens.spacing.s,
          tokens.spacing.l,
          tokens.spacing.l,
        ),
        child: Column(
          mainAxisSize: isExpanded ? MainAxisSize.max : MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (title != null)
              Padding(
                padding: EdgeInsets.only(bottom: tokens.spacing.m),
                child: Semantics(
                  header: true,
                  child: Text(
                    title!,
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: theme.colorScheme.onSurface,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            if (isExpanded)
              Expanded(child: child)
            else
              Flexible(fit: FlexFit.loose, child: child),
          ],
        ),
      ),
    );
  }
}

/// Glass confirmation dialog.
abstract final class PiggyConfirmDialog {
  /// Shows the dialog and completes with `true` when confirmed, `false` when
  /// cancelled.
  static Future<bool> show(
    BuildContext context, {
    required String title,
    String? message,
    String confirmLabel = 'Confirm',
    String cancelLabel = 'Cancel',
    bool destructive = false,
  }) async {
    final NavigatorState navigator = Navigator.of(context, rootNavigator: true);
    final bool? result = await GlassDialog.show<bool>(
      context: context,
      title: title,
      message: message,
      actions: <GlassDialogAction>[
        GlassDialogAction(
          label: cancelLabel,
          onPressed: () => navigator.pop(false),
        ),
        GlassDialogAction(
          label: confirmLabel,
          isPrimary: !destructive,
          isDestructive: destructive,
          onPressed: () => navigator.pop(true),
        ),
      ],
    );
    return result ?? false;
  }
}

/// Semantic kind of a [PiggyToast].
enum PiggyToastType { success, error, info, warning }

/// Short-lived glass feedback message.
abstract final class PiggyToast {
  /// Shows [message] and returns a callback that dismisses it early.
  static VoidCallback show(
    BuildContext context, {
    required String message,
    PiggyToastType type = PiggyToastType.info,
    Duration duration = const Duration(seconds: 3),
  }) {
    final OverlayState overlay = Overlay.of(context);
    final CapturedThemes themes = InheritedTheme.capture(
      from: context,
      to: overlay.context,
    );
    late final OverlayEntry entry;
    Timer? timer;
    bool dismissed = false;

    void dismiss() {
      if (dismissed) return;
      dismissed = true;
      timer?.cancel();
      entry.remove();
    }

    entry = OverlayEntry(
      builder: (BuildContext overlayContext) => themes.wrap(
        _PiggyToastOverlay(message: message, type: type, onDismissed: dismiss),
      ),
    );
    overlay.insert(entry);
    if (duration > Duration.zero) {
      timer = Timer(duration, dismiss);
    }
    return dismiss;
  }
}

class _PiggyToastOverlay extends StatelessWidget {
  const _PiggyToastOverlay({
    required this.message,
    required this.type,
    required this.onDismissed,
  });

  final String message;
  final PiggyToastType type;
  final VoidCallback onDismissed;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final PiggyTokens tokens = PiggyTokens.of(context);
    final GlassAccessibilityData accessibility = GlassAccessibilityData.of(
      context,
    );
    final (Color, IconData) appearance = switch (type) {
      PiggyToastType.success => (tokens.income, Icons.check_circle_rounded),
      PiggyToastType.error => (theme.colorScheme.error, Icons.error_rounded),
      PiggyToastType.info => (theme.colorScheme.primary, Icons.info_rounded),
      PiggyToastType.warning => (
        theme.colorScheme.tertiary,
        Icons.warning_rounded,
      ),
    };
    final Color accent = appearance.$1;

    return Positioned(
      left: tokens.spacing.l,
      right: tokens.spacing.l,
      bottom: MediaQuery.paddingOf(context).bottom + tokens.spacing.l,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Dismissible(
            key: UniqueKey(),
            direction: DismissDirection.horizontal,
            onDismissed: (_) => onDismissed(),
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: 1),
              duration: accessibility.reduceMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              builder: (BuildContext context, double value, Widget? child) {
                return Opacity(
                  opacity: value,
                  child: Transform.translate(
                    offset: Offset(
                      0,
                      accessibility.reduceMotion ? 0 : 8 * (1 - value),
                    ),
                    child: child,
                  ),
                );
              },
              child: Semantics(
                liveRegion: true,
                label: message,
                child: ClipRRect(
                  borderRadius: tokens.radii.pillBorderRadius,
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: accessibility.reduceTransparency
                            ? theme.colorScheme.surface.withValues(alpha: 0.96)
                            : tokens.glassTint,
                        borderRadius: tokens.radii.pillBorderRadius,
                        border: Border.all(
                          color: Color.alphaBlend(
                            accent.withValues(alpha: 0.2),
                            tokens.glassBorder,
                          ),
                        ),
                        boxShadow: <BoxShadow>[
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.12),
                            blurRadius: 24,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: tokens.spacing.l,
                          vertical: tokens.spacing.m,
                        ),
                        child: ExcludeSemantics(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Icon(appearance.$2, color: accent, size: 20),
                              SizedBox(width: tokens.spacing.m),
                              Flexible(
                                child: Text(
                                  message,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: theme.colorScheme.onSurface,
                                    fontWeight: FontWeight.w600,
                                    decoration: TextDecoration.none,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
