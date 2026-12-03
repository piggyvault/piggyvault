import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:piggy_flutter/design_system/design_system.dart';

/// WCAG 2.x relative luminance of an opaque color.
double _relativeLuminance(Color color) {
  double channel(double value) => value <= 0.04045
      ? value / 12.92
      : math.pow((value + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * channel(color.r) +
      0.7152 * channel(color.g) +
      0.0722 * channel(color.b);
}

/// WCAG 2.x contrast ratio between two opaque colors.
double contrastRatio(Color a, Color b) {
  final double la = _relativeLuminance(a);
  final double lb = _relativeLuminance(b);
  final double lighter = math.max(la, lb);
  final double darker = math.min(la, lb);
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  test('contrast helper matches known WCAG values', () {
    expect(
      contrastRatio(const Color(0xFF000000), const Color(0xFFFFFFFF)),
      closeTo(21, 0.01),
    );
    expect(
      contrastRatio(const Color(0xFFFFFFFF), const Color(0xFFFFFFFF)),
      closeTo(1, 0.01),
    );
    expect(
      contrastRatio(const Color(0xFF767676), const Color(0xFFFFFFFF)),
      closeTo(4.54, 0.01),
    );
  });

  final Map<String, (ThemeData, PiggyTokens, Brightness)> themes =
      <String, (ThemeData, PiggyTokens, Brightness)>{
        'light': (PiggyTheme.light(), PiggyTokens.light, Brightness.light),
        'dark': (PiggyTheme.dark(), PiggyTokens.dark, Brightness.dark),
      };

  for (final MapEntry<String, (ThemeData, PiggyTokens, Brightness)> entry
      in themes.entries) {
    final String name = entry.key;
    final (ThemeData theme, PiggyTokens expectedTokens, Brightness brightness) =
        entry.value;

    group('$name theme', () {
      test('registers PiggyTokens and uses the canvas', () {
        final PiggyTokens? tokens = theme.extension<PiggyTokens>();
        expect(tokens, isNotNull);
        expect(tokens, expectedTokens);
        expect(theme.brightness, brightness);
        expect(theme.colorScheme.brightness, brightness);
        expect(theme.scaffoldBackgroundColor, expectedTokens.canvas);
        expect(theme.colorScheme.surface, expectedTokens.surface);
        expect(theme.textTheme.bodyMedium?.fontFamily, PiggyTheme.fontFamily);
      });

      test('onSurface meets WCAG AA on surface and canvas', () {
        final Color onSurface = theme.colorScheme.onSurface;
        expect(
          contrastRatio(onSurface, expectedTokens.surface),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          contrastRatio(onSurface, expectedTokens.canvas),
          greaterThanOrEqualTo(4.5),
        );
      });

      test('semantic amount colors meet WCAG AA on surface', () {
        for (final Color color in <Color>[
          expectedTokens.income,
          expectedTokens.expense,
          expectedTokens.transfer,
        ]) {
          expect(
            contrastRatio(color, expectedTokens.surface),
            greaterThanOrEqualTo(4.5),
            reason: '$color on ${expectedTokens.surface}',
          );
        }
      });

      test('glass theme pins the requested brightness', () {
        expect(PiggyTheme.glass(brightness).brightness, brightness);
      });
    });
  }

  test('semantic colors stay distinct', () {
    for (final PiggyTokens tokens in <PiggyTokens>[
      PiggyTokens.light,
      PiggyTokens.dark,
    ]) {
      expect(<Color>{
        tokens.income,
        tokens.expense,
        tokens.transfer,
      }, hasLength(3));
    }
  });

  test('tokens lerp and copyWith', () {
    expect(PiggyTokens.light.lerp(PiggyTokens.dark, 0), PiggyTokens.light);
    expect(PiggyTokens.light.lerp(PiggyTokens.dark, 1), PiggyTokens.dark);
    expect(PiggyTokens.light.lerp(null, 0.5), PiggyTokens.light);
    final PiggyTokens changed = PiggyTokens.light.copyWith(
      income: const Color(0xFF000000),
    );
    expect(changed.income, const Color(0xFF000000));
    expect(changed.expense, PiggyTokens.light.expense);
    expect(PiggyTokens.light.spacing.l, 16);
    expect(PiggyTokens.light.radii.card, 20);
    expect(PiggyTokens.light.radii.sheet, 28);
    expect(PiggyTokens.light.radii.pill, 999);
  });

  testWidgets('PiggyTokens.of resolves the ambient theme', (
    WidgetTester tester,
  ) async {
    late PiggyTokens resolved;
    await tester.pumpWidget(
      MaterialApp(
        theme: PiggyTheme.light(),
        darkTheme: PiggyTheme.dark(),
        themeMode: ThemeMode.dark,
        home: Builder(
          builder: (BuildContext context) {
            resolved = PiggyTokens.of(context);
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    expect(resolved, PiggyTokens.dark);
  });
}
