import 'package:material_ui/material_ui.dart';
import 'package:piggy_flutter/design_system/design_system.dart';
import 'package:piggy_flutter/utils/uidata.dart';

/// The token canvas with a soft brand wash at the top, behind the auth
/// screens (splash, login).
class AuthBackdrop extends StatelessWidget {
  const AuthBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final PiggyTokens tokens = PiggyTokens.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: const <double>[0, 0.55],
          colors: <Color>[colors.primaryContainer, tokens.canvas],
        ),
      ),
      child: child,
    );
  }
}

/// The Piggy logo, name and an optional [subtitle].
class AuthHero extends StatelessWidget {
  const AuthHero({super.key, this.subtitle, this.logoRadius = 48});

  final String? subtitle;
  final double logoRadius;

  @override
  Widget build(BuildContext context) {
    final PiggyTokens tokens = PiggyTokens.of(context);
    final ThemeData theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Hero(
          tag: 'hero',
          child: Container(
            width: logoRadius * 2,
            height: logoRadius * 2,
            padding: EdgeInsets.all(tokens.spacing.m),
            decoration: BoxDecoration(
              color: tokens.surface,
              shape: BoxShape.circle,
            ),
            child: Image.asset(
              'graphics/logo.png',
              semanticLabel: '${UIData.appName} logo',
            ),
          ),
        ),
        SizedBox(height: tokens.spacing.l),
        Semantics(
          header: true,
          child: Text(
            UIData.appName,
            style: theme.textTheme.headlineMedium?.copyWith(
              color: theme.colorScheme.onSurface,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        if (subtitle != null) ...<Widget>[
          SizedBox(height: tokens.spacing.xs),
          Text(
            subtitle!,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}
