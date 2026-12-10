import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:piggy_flutter/utils/adaptive_layout.dart';

void main() {
  testWidgets('side strip portal is positioned, interactive, and route-aware', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(466, 678);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final navigatorKey = GlobalKey<NavigatorState>();
    var tapCount = 0;

    await tester.pumpWidget(
      _framedApp(
        const EdgeInsets.only(right: 84),
        MaterialApp(
          navigatorKey: navigatorKey,
          home: Scaffold(
            body: SideStripPortal(
              side: VerticalControlsSide.right,
              child: GestureDetector(
                key: const Key('strip-control'),
                onTap: () => tapCount++,
                child: const SizedBox(
                  width: 64,
                  height: 64,
                  child: ColoredBox(color: Colors.red),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    final stripControl = find.byKey(const Key('strip-control'));
    expect(stripControl, findsOneWidget);
    final stripRect = tester.getRect(stripControl);
    expect(stripRect.left, greaterThanOrEqualTo(382));
    expect(stripRect.right, lessThanOrEqualTo(466));

    await tester.tap(stripControl);
    expect(tapCount, 1);

    navigatorKey.currentState!.push<void>(
      MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('pushed route')),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('pushed route'), findsOneWidget);
    expect(stripControl, findsNothing);
  });

  testWidgets('navigator state survives an inset change', (tester) async {
    tester.view.physicalSize = const Size(466, 678);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final navigatorKey = GlobalKey<NavigatorState>();

    Widget buildApp(EdgeInsets insets) => _framedApp(
      insets,
      MaterialApp(
        navigatorKey: navigatorKey,
        home: const Scaffold(body: Text('home route')),
      ),
    );

    await tester.pumpWidget(buildApp(EdgeInsets.zero));
    navigatorKey.currentState!.push<void>(
      MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('retained route')),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('retained route'), findsOneWidget);

    await tester.pumpWidget(buildApp(const EdgeInsets.only(right: 84)));
    await tester.pumpAndSettle();

    expect(find.text('retained route'), findsOneWidget);
  });
}

Widget _framedApp(EdgeInsets insets, Widget app) {
  return MediaQuery(
    data: MediaQueryData(
      size: const Size(466, 678),
      padding: insets,
      viewPadding: insets,
    ),
    child: AdaptiveFrame(child: app),
  );
}
