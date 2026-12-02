import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:piggy_flutter/widgets/liquid_glass_add_button.dart';

void main() {
  testWidgets('liquid glass add button renders and invokes its action', (
    tester,
  ) async {
    var pressed = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: LiquidGlassAddButton(
              tooltip: 'Add item',
              onPressed: () => pressed = true,
            ),
          ),
        ),
      ),
    );

    expect(find.byTooltip('Add item'), findsOneWidget);
    expect(find.byType(GlassIconButton), findsOneWidget);
    expect(find.byIcon(CupertinoIcons.add), findsOneWidget);

    await tester.tap(find.byTooltip('Add item'));
    expect(pressed, isTrue);
  });
}
