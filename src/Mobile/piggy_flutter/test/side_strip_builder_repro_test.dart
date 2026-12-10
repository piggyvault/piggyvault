import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:piggy_flutter/design_system/design_system.dart';
import 'package:piggy_flutter/utils/adaptive_layout.dart';

void main() {
  testWidgets('strip portal renders when frame is the MaterialApp builder', (
    tester,
  ) async {
    var tapped = false;
    tester.view.physicalSize = const Size(466, 678);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(right: 84, bottom: 34);
    tester.view.viewPadding = const FakeViewPadding(right: 84, bottom: 34);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => AdaptiveFrame(
          backgroundColor: PiggyTokens.light.canvas,
          child: child ?? const SizedBox.shrink(),
        ),
        home: Scaffold(
          body: Builder(
            builder: (context) {
              final side = AdaptiveLayout.verticalControlsSide(context);
              return Stack(
                children: [
                  Text('side=$side'),
                  if (side != null)
                    SideStripPortal(
                      side: side,
                      child: SafeArea(
                        child: SizedBox(
                          key: const Key('strip-control'),
                          width: 64,
                          height: 64,
                          child: Center(
                            child: FloatingActionButton(
                              onPressed: () => tapped = true,
                              child: const Icon(Icons.add),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('side=VerticalControlsSide.right'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is ColoredBox && widget.color == PiggyTokens.light.canvas,
      ),
      findsOneWidget,
    );
    final strip = find.byKey(const Key('strip-control'));
    expect(strip, findsOneWidget);
    final rect = tester.getRect(strip);
    expect(rect.left, greaterThanOrEqualTo(382));
    expect(rect.width, 64);

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pump();
    expect(tapped, isTrue);
  });
}
