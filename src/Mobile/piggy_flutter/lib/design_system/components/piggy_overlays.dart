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
    return GlassToast.show(
      context,
      message: message,
      duration: duration,
      type: switch (type) {
        PiggyToastType.success => GlassToastType.success,
        PiggyToastType.error => GlassToastType.error,
        PiggyToastType.info => GlassToastType.info,
        PiggyToastType.warning => GlassToastType.warning,
      },
    );
  }
}
