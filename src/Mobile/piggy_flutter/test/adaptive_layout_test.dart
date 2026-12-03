import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:piggy_flutter/design_system/design_system.dart';
import 'package:piggy_flutter/utils/adaptive_layout.dart';

void main() {
  testWidgets('bottom bar inset defaults to 62 and can be overridden', (
    tester,
  ) async {
    double? defaultHeight;
    double? overriddenHeight;

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            defaultHeight = BottomBarInset.of(context);
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: BottomBarInset(
          height: 0,
          child: Builder(
            builder: (context) {
              overriddenHeight = BottomBarInset.of(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );

    expect(defaultHeight, 62);
    expect(overriddenHeight, 0);
  });

  testWidgets('compact width passes the child through unchanged', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const child = ColoredBox(color: Colors.red);

    await tester.pumpWidget(
      const MediaQuery(
        data: MediaQueryData(size: Size(400, 800)),
        child: AdaptiveFrame(child: child),
      ),
    );

    expect(find.byWidget(child), findsOneWidget);
    expect(tester.getSize(find.byWidget(child)), const Size(400, 800));
  });

  testWidgets('cover safe area constrains content and keeps bottom inset', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(466, 678);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    late MediaQueryData childMediaQuery;

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(466, 678),
          padding: EdgeInsets.fromLTRB(0, 0, 84, 34),
          viewPadding: EdgeInsets.fromLTRB(0, 0, 84, 34),
          viewInsets: EdgeInsets.fromLTRB(0, 0, 84, 300),
        ),
        child: AdaptiveFrame(
          child: Builder(
            builder: (context) {
              childMediaQuery = MediaQuery.of(context);
              return const SizedBox.expand(key: Key('cover-child'));
            },
          ),
        ),
      ),
    );

    final child = find.byKey(const Key('cover-child'));
    expect(tester.getSize(child), const Size(382, 678));
    expect(tester.getTopLeft(child), Offset.zero);
    expect(childMediaQuery.size, const Size(382, 678));
    expect(childMediaQuery.padding, const EdgeInsets.only(bottom: 34));
    expect(childMediaQuery.viewPadding, const EdgeInsets.only(bottom: 34));
    expect(childMediaQuery.viewInsets, const EdgeInsets.only(bottom: 300));
  });

  testWidgets('side strip keeps the full safe content width', (tester) async {
    tester.view.physicalSize = const Size(951, 669);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    late MediaQueryData childMediaQuery;

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(951, 669),
          padding: EdgeInsets.only(right: 84),
          viewPadding: EdgeInsets.only(right: 84),
          viewInsets: EdgeInsets.only(right: 84, bottom: 300),
          displayFeatures: [
            DisplayFeature(
              bounds: Rect.fromLTWH(100, 100, 20, 30),
              type: DisplayFeatureType.hinge,
              state: DisplayFeatureState.postureFlat,
            ),
            DisplayFeature(
              bounds: Rect.fromLTWH(20, 100, 20, 30),
              type: DisplayFeatureType.fold,
              state: DisplayFeatureState.unknown,
            ),
          ],
        ),
        child: AdaptiveFrame(
          child: Builder(
            builder: (context) {
              childMediaQuery = MediaQuery.of(context);
              return const SizedBox.expand(key: Key('inner-child'));
            },
          ),
        ),
      ),
    );

    final child = find.byKey(const Key('inner-child'));
    expect(tester.getSize(child), const Size(867, 669));
    expect(tester.getTopLeft(child), Offset.zero);
    expect(childMediaQuery.size, const Size(867, 669));
    expect(childMediaQuery.padding, EdgeInsets.zero);
    expect(childMediaQuery.viewPadding, EdgeInsets.zero);
    expect(childMediaQuery.viewInsets, const EdgeInsets.only(bottom: 300));
    expect(childMediaQuery.displayFeatures, hasLength(2));
    expect(
      childMediaQuery.displayFeatures[0].bounds,
      const Rect.fromLTWH(100, 100, 20, 30),
    );
    expect(
      childMediaQuery.displayFeatures[1].bounds,
      const Rect.fromLTWH(20, 100, 20, 30),
    );
  });

  testWidgets('expanded content without a side strip stays centered', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(951, 669);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    late MediaQueryData childMediaQuery;

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(951, 669),
          displayFeatures: [
            DisplayFeature(
              bounds: Rect.fromLTWH(200, 100, 20, 30),
              type: DisplayFeatureType.hinge,
              state: DisplayFeatureState.postureFlat,
            ),
            DisplayFeature(
              bounds: Rect.fromLTWH(20, 100, 20, 30),
              type: DisplayFeatureType.fold,
              state: DisplayFeatureState.unknown,
            ),
          ],
        ),
        child: AdaptiveFrame(
          child: Builder(
            builder: (context) {
              childMediaQuery = MediaQuery.of(context);
              return const SizedBox.expand(key: Key('expanded-child'));
            },
          ),
        ),
      ),
    );

    final child = find.byKey(const Key('expanded-child'));
    expect(tester.getSize(child), const Size(720, 669));
    expect(tester.getTopLeft(child), const Offset(115.5, 0));
    expect(childMediaQuery.displayFeatures, hasLength(1));
    expect(
      childMediaQuery.displayFeatures.single.bounds,
      const Rect.fromLTWH(84.5, 100, 20, 30),
    );
  });

  testWidgets('scaffold fills the safe width beside a side strip', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(951, 669);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(right: 84);
    tester.view.viewPadding = const FakeViewPadding(right: 84);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: PiggyTheme.light(),
        builder: (context, child) => PiggyDesignScope(
          child: AdaptiveFrame(child: child ?? const SizedBox.shrink()),
        ),
        home: const PiggyScaffold(title: 'Overview'),
      ),
    );

    expect(tester.getSize(find.byType(CustomScrollView)).width, 867);
  });

  testWidgets('rotated inner screen preserves its top inset', (tester) async {
    tester.view.physicalSize = const Size(669, 951);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    late MediaQueryData childMediaQuery;
    const data = MediaQueryData(
      size: Size(669, 951),
      padding: EdgeInsets.only(top: 82),
      viewPadding: EdgeInsets.only(top: 82),
    );

    await tester.pumpWidget(
      MediaQuery(
        data: data,
        child: AdaptiveFrame(
          child: Builder(
            builder: (context) {
              childMediaQuery = MediaQuery.of(context);
              return const SizedBox.expand();
            },
          ),
        ),
      ),
    );

    expect(childMediaQuery.size, const Size(669, 951));
    expect(childMediaQuery.padding, const EdgeInsets.only(top: 82));
    expect(childMediaQuery.viewPadding, const EdgeInsets.only(top: 82));
  });

  testWidgets('vertical controls side follows window insets and shape', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    Future<void> expectSide(
      Size size,
      EdgeInsets insets,
      VerticalControlsSide? expected,
    ) async {
      tester.view.physicalSize = size;
      VerticalControlsSide? controlsSide;
      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(
            size: size,
            padding: insets,
            viewPadding: insets,
          ),
          child: AdaptiveFrame(
            child: Builder(
              builder: (context) {
                controlsSide = AdaptiveLayout.verticalControlsSide(context);
                return const SizedBox.expand();
              },
            ),
          ),
        ),
      );
      expect(controlsSide, expected);
    }

    await expectSide(
      const Size(466, 678),
      const EdgeInsets.only(right: 84),
      VerticalControlsSide.right,
    );
    await expectSide(
      const Size(678, 466),
      const EdgeInsets.only(left: 84),
      VerticalControlsSide.left,
    );
    await expectSide(
      const Size(678, 466),
      const EdgeInsets.symmetric(horizontal: 32),
      VerticalControlsSide.right,
    );
    await expectSide(
      const Size(669, 951),
      const EdgeInsets.only(top: 82),
      null,
    );
    await expectSide(
      const Size(951, 669),
      const EdgeInsets.only(right: 84),
      VerticalControlsSide.right,
    );
    await expectSide(const Size(469, 669), EdgeInsets.zero, null);
    await expectSide(const Size(400, 800), EdgeInsets.zero, null);
    await expectSide(
      const Size(800, 380),
      EdgeInsets.zero,
      VerticalControlsSide.right,
    );
  });
}
