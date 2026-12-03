import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:piggy_flutter/design_system/tokens/piggy_tokens.dart';

/// Visual hierarchy for a [PiggyButton].
enum PiggyButtonStyle { primary, secondary, quiet }

/// A branded labeled action backed by the Liquid Glass button.
class PiggyButton extends StatelessWidget {
  const PiggyButton({
    super.key,
    required this.onPressed,
    required this.child,
    this.label,
    this.icon,
    this.style = PiggyButtonStyle.primary,
    this.foregroundColor,
    this.height = 52,
    this.width,
    this.expand = false,
    this.padding = const EdgeInsets.symmetric(horizontal: 20),
  });

  final VoidCallback? onPressed;
  final Widget child;
  final String? label;
  final Widget? icon;
  final PiggyButtonStyle style;
  final Color? foregroundColor;
  final double? height;
  final double? width;
  final bool expand;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final PiggyTokens tokens = PiggyTokens.of(context);
    final GlassButtonStyle glassStyle = switch (style) {
      PiggyButtonStyle.primary => GlassButtonStyle.prominent,
      PiggyButtonStyle.secondary => GlassButtonStyle.filled,
      PiggyButtonStyle.quiet => GlassButtonStyle.transparent,
    };
    final Color textColor =
        foregroundColor ??
        switch (style) {
          PiggyButtonStyle.primary => colors.onPrimary,
          PiggyButtonStyle.secondary => colors.onSurface,
          PiggyButtonStyle.quiet => colors.primary,
        };
    final Widget content = icon == null
        ? child
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              IconTheme.merge(
                data: IconThemeData(color: textColor, size: 20),
                child: icon!,
              ),
              SizedBox(width: tokens.spacing.s),
              Flexible(child: child),
            ],
          );

    return GlassButton.custom(
      label: label ?? '',
      onTap: onPressed ?? _disabledTap,
      enabled: onPressed != null,
      width: width ?? (expand ? double.infinity : null),
      height: height,
      shape: LiquidRoundedSuperellipse(borderRadius: tokens.radii.card),
      tintColor: style == PiggyButtonStyle.primary ? colors.primary : null,
      surfaceStyle: style == PiggyButtonStyle.primary
          ? GlassSurfaceStyle.glass
          : null,
      style: glassStyle,
      child: Padding(
        padding: padding,
        child: Center(
          child: DefaultTextStyle.merge(
            style:
                theme.textTheme.labelLarge?.copyWith(color: textColor) ??
                TextStyle(color: textColor),
            child: content,
          ),
        ),
      ),
    );
  }
}

/// An accessible, tooltip-enabled Liquid Glass icon action.
class PiggyIconButton extends StatelessWidget {
  const PiggyIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.tooltip,
    this.iconColor,
    this.size = 48,
    this.iconSize,
    this.style = PiggyButtonStyle.secondary,
    this.useOwnLayer = true,
  });

  final Widget icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final Color? iconColor;
  final double size;
  final double? iconSize;
  final PiggyButtonStyle style;
  final bool useOwnLayer;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Widget button = GlassIconButton(
      icon: icon,
      onPressed: onPressed,
      size: size,
      iconSize: iconSize,
      iconColor:
          iconColor ??
          (style == PiggyButtonStyle.primary
              ? theme.colorScheme.onPrimary
              : theme.colorScheme.onSurfaceVariant),
      tintColor: style == PiggyButtonStyle.primary
          ? theme.colorScheme.primary
          : null,
      surfaceStyle: style == PiggyButtonStyle.primary
          ? GlassSurfaceStyle.glass
          : null,
      style: switch (style) {
        PiggyButtonStyle.primary => GlassButtonStyle.prominent,
        PiggyButtonStyle.secondary => GlassButtonStyle.filled,
        PiggyButtonStyle.quiet => GlassButtonStyle.transparent,
      },
      useOwnLayer: useOwnLayer,
      semanticLabel: tooltip,
    );
    return tooltip == null ? button : Tooltip(message: tooltip!, child: button);
  }
}

void _disabledTap() {}
