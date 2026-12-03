import 'package:material_ui/material_ui.dart';
import 'package:piggy_flutter/design_system/tokens/piggy_tokens.dart';

/// Solid content surface with the shared card radius.
class PiggyCard extends StatelessWidget {
  const PiggyCard({super.key, required this.child, this.padding, this.onTap});

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final PiggyTokens tokens = PiggyTokens.of(context);
    return Material(
      color: tokens.surface,
      borderRadius: tokens.radii.cardBorderRadius,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: padding ?? EdgeInsets.all(tokens.spacing.l),
          child: child,
        ),
      ),
    );
  }
}

/// A titled group of rows rendered on a single [PiggyCard].
class PiggySection extends StatelessWidget {
  const PiggySection({
    super.key,
    this.header,
    this.footer,
    required this.children,
  });

  final String? header;
  final String? footer;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final PiggyTokens tokens = PiggyTokens.of(context);
    final ThemeData theme = Theme.of(context);
    final TextStyle? captionStyle = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: tokens.spacing.l,
        vertical: tokens.spacing.s,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (header != null)
            Padding(
              padding: EdgeInsets.fromLTRB(
                tokens.spacing.l,
                0,
                tokens.spacing.l,
                tokens.spacing.s,
              ),
              child: Semantics(
                header: true,
                child: Text(
                  header!,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          PiggyCard(
            padding: EdgeInsets.zero,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                for (int index = 0; index < children.length; index++) ...[
                  if (index > 0) Divider(indent: tokens.spacing.l),
                  children[index],
                ],
              ],
            ),
          ),
          if (footer != null)
            Padding(
              padding: EdgeInsets.fromLTRB(
                tokens.spacing.l,
                tokens.spacing.s,
                tokens.spacing.l,
                0,
              ),
              child: Text(footer!, style: captionStyle),
            ),
        ],
      ),
    );
  }
}

/// A standard row for sections and lists.
class PiggyListTile extends StatelessWidget {
  const PiggyListTile({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.onTap,
    this.enabled = true,
  });

  final Widget title;
  final Widget? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final PiggyTokens tokens = PiggyTokens.of(context);
    return ListTile(
      title: title,
      subtitle: subtitle,
      leading: leading,
      trailing: trailing,
      onTap: onTap,
      enabled: enabled,
      contentPadding: EdgeInsets.symmetric(horizontal: tokens.spacing.l),
      minVerticalPadding: tokens.spacing.m,
    );
  }
}

/// Financial meaning of an amount.
enum PiggyAmountType { income, expense, transfer, neutral }

/// A formatted financial amount with semantic color and tabular figures.
///
/// The text scales down (never wraps or clips) when space is constrained.
class PiggyAmountText extends StatelessWidget {
  const PiggyAmountText(
    this.amount, {
    super.key,
    this.type = PiggyAmountType.neutral,
    this.style,
    this.alignment = AlignmentDirectional.centerStart,
    this.semanticsLabel,
  });

  /// The already formatted amount, e.g. `-1,250.00 INR`.
  final String amount;
  final PiggyAmountType type;
  final TextStyle? style;
  final AlignmentGeometry alignment;
  final String? semanticsLabel;

  /// Maps a signed value to its semantic type (zero is neutral).
  static PiggyAmountType typeForValue(num value) {
    if (value > 0) {
      return PiggyAmountType.income;
    }
    if (value < 0) {
      return PiggyAmountType.expense;
    }
    return PiggyAmountType.neutral;
  }

  /// The color used for [type] in the ambient theme.
  static Color colorFor(BuildContext context, PiggyAmountType type) {
    final PiggyTokens tokens = PiggyTokens.of(context);
    return switch (type) {
      PiggyAmountType.income => tokens.income,
      PiggyAmountType.expense => tokens.expense,
      PiggyAmountType.transfer => tokens.transfer,
      PiggyAmountType.neutral => Theme.of(context).colorScheme.onSurface,
    };
  }

  @override
  Widget build(BuildContext context) {
    final TextStyle base =
        style ?? Theme.of(context).textTheme.titleMedium ?? const TextStyle();
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: alignment,
      child: Text(
        amount,
        maxLines: 1,
        softWrap: false,
        semanticsLabel: semanticsLabel,
        style: base.copyWith(
          color: colorFor(context, type),
          fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}
