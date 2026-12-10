import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

/// Shared spacing scale used by every `Piggy*` component.
@immutable
class PiggySpacing {
  const PiggySpacing({
    this.xs = 4,
    this.s = 8,
    this.m = 12,
    this.l = 16,
    this.xl = 24,
    this.xxl = 32,
  });

  final double xs;
  final double s;
  final double m;
  final double l;
  final double xl;
  final double xxl;

  PiggySpacing copyWith({
    double? xs,
    double? s,
    double? m,
    double? l,
    double? xl,
    double? xxl,
  }) {
    return PiggySpacing(
      xs: xs ?? this.xs,
      s: s ?? this.s,
      m: m ?? this.m,
      l: l ?? this.l,
      xl: xl ?? this.xl,
      xxl: xxl ?? this.xxl,
    );
  }

  static PiggySpacing lerp(PiggySpacing a, PiggySpacing b, double t) {
    return PiggySpacing(
      xs: lerpDouble(a.xs, b.xs, t)!,
      s: lerpDouble(a.s, b.s, t)!,
      m: lerpDouble(a.m, b.m, t)!,
      l: lerpDouble(a.l, b.l, t)!,
      xl: lerpDouble(a.xl, b.xl, t)!,
      xxl: lerpDouble(a.xxl, b.xxl, t)!,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is PiggySpacing &&
      other.xs == xs &&
      other.s == s &&
      other.m == m &&
      other.l == l &&
      other.xl == xl &&
      other.xxl == xxl;

  @override
  int get hashCode => Object.hash(xs, s, m, l, xl, xxl);
}

/// Shared corner radii used by every `Piggy*` component.
@immutable
class PiggyRadii {
  const PiggyRadii({this.card = 20, this.sheet = 28, this.pill = 999});

  final double card;
  final double sheet;
  final double pill;

  BorderRadius get cardBorderRadius => BorderRadius.circular(card);
  BorderRadius get sheetBorderRadius => BorderRadius.circular(sheet);
  BorderRadius get pillBorderRadius => BorderRadius.circular(pill);

  PiggyRadii copyWith({double? card, double? sheet, double? pill}) {
    return PiggyRadii(
      card: card ?? this.card,
      sheet: sheet ?? this.sheet,
      pill: pill ?? this.pill,
    );
  }

  static PiggyRadii lerp(PiggyRadii a, PiggyRadii b, double t) {
    return PiggyRadii(
      card: lerpDouble(a.card, b.card, t)!,
      sheet: lerpDouble(a.sheet, b.sheet, t)!,
      pill: lerpDouble(a.pill, b.pill, t)!,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is PiggyRadii &&
      other.card == card &&
      other.sheet == sheet &&
      other.pill == pill;

  @override
  int get hashCode => Object.hash(card, sheet, pill);
}

/// The single source of truth for Piggy's canvas, surfaces, semantic
/// financial colors, glass tint, spacing and radii.
///
/// Read it with [PiggyTokens.of]; both `PiggyTheme.light()` and
/// `PiggyTheme.dark()` register an instance as a [ThemeExtension].
@immutable
class PiggyTokens extends ThemeExtension<PiggyTokens> {
  const PiggyTokens({
    required this.canvas,
    required this.surface,
    required this.surfaceMuted,
    required this.income,
    required this.expense,
    required this.transfer,
    required this.glassTint,
    required this.glassBorder,
    this.spacing = const PiggySpacing(),
    this.radii = const PiggyRadii(),
  });

  /// Light tokens. The canvas keeps the legacy app background (`0xFFF2F3F8`).
  /// Income and expense keep the legacy hues, darkened so amounts reach
  /// WCAG AA (4.5:1) on [surface].
  static const PiggyTokens light = PiggyTokens(
    canvas: Color(0xFFF2F3F8),
    surface: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFE9ECF2),
    income: Color(0xFF1E7B34),
    expense: Color(0xFFC62828),
    transfer: Color(0xFF1565C0),
    glassTint: Color(0x99FFFFFF),
    glassBorder: Color(0x80FFFFFF),
  );

  /// Dark tokens with contrast-safe semantic colors on [surface].
  static const PiggyTokens dark = PiggyTokens(
    canvas: Color(0xFF101216),
    surface: Color(0xFF1C1F26),
    surfaceMuted: Color(0xFF262A33),
    income: Color(0xFF6FD38A),
    expense: Color(0xFFFF8A80),
    transfer: Color(0xFF82B1FF),
    glassTint: Color(0x661C1F26),
    glassBorder: Color(0x33FFFFFF),
  );

  final Color canvas;
  final Color surface;
  final Color surfaceMuted;
  final Color income;
  final Color expense;
  final Color transfer;
  final Color glassTint;
  final Color glassBorder;
  final PiggySpacing spacing;
  final PiggyRadii radii;

  /// Returns the tokens of the ambient theme, falling back to the tokens that
  /// match the theme brightness when no extension is registered.
  static PiggyTokens of(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return theme.extension<PiggyTokens>() ??
        (theme.brightness == Brightness.dark ? dark : light);
  }

  @override
  PiggyTokens copyWith({
    Color? canvas,
    Color? surface,
    Color? surfaceMuted,
    Color? income,
    Color? expense,
    Color? transfer,
    Color? glassTint,
    Color? glassBorder,
    PiggySpacing? spacing,
    PiggyRadii? radii,
  }) {
    return PiggyTokens(
      canvas: canvas ?? this.canvas,
      surface: surface ?? this.surface,
      surfaceMuted: surfaceMuted ?? this.surfaceMuted,
      income: income ?? this.income,
      expense: expense ?? this.expense,
      transfer: transfer ?? this.transfer,
      glassTint: glassTint ?? this.glassTint,
      glassBorder: glassBorder ?? this.glassBorder,
      spacing: spacing ?? this.spacing,
      radii: radii ?? this.radii,
    );
  }

  @override
  PiggyTokens lerp(covariant ThemeExtension<PiggyTokens>? other, double t) {
    if (other is! PiggyTokens) {
      return this;
    }
    return PiggyTokens(
      canvas: Color.lerp(canvas, other.canvas, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceMuted: Color.lerp(surfaceMuted, other.surfaceMuted, t)!,
      income: Color.lerp(income, other.income, t)!,
      expense: Color.lerp(expense, other.expense, t)!,
      transfer: Color.lerp(transfer, other.transfer, t)!,
      glassTint: Color.lerp(glassTint, other.glassTint, t)!,
      glassBorder: Color.lerp(glassBorder, other.glassBorder, t)!,
      spacing: PiggySpacing.lerp(spacing, other.spacing, t),
      radii: PiggyRadii.lerp(radii, other.radii, t),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is PiggyTokens &&
      other.canvas == canvas &&
      other.surface == surface &&
      other.surfaceMuted == surfaceMuted &&
      other.income == income &&
      other.expense == expense &&
      other.transfer == transfer &&
      other.glassTint == glassTint &&
      other.glassBorder == glassBorder &&
      other.spacing == spacing &&
      other.radii == radii;

  @override
  int get hashCode => Object.hash(
    canvas,
    surface,
    surfaceMuted,
    income,
    expense,
    transfer,
    glassTint,
    glassBorder,
    spacing,
    radii,
  );
}
