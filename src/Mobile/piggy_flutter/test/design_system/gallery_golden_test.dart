import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:piggy_flutter/design_system/design_system.dart';
import 'package:piggy_flutter/design_system/gallery/component_gallery.dart';

Future<void> _loadWorkSans() async {
  final FontLoader loader = FontLoader(PiggyTheme.fontFamily);
  for (final String weight in <String>[
    'Regular',
    'Medium',
    'SemiBold',
    'Bold',
  ]) {
    loader.addFont(rootBundle.load('assets/fonts/WorkSans-$weight.ttf'));
  }
  await loader.load();
}

void main() {
  setUpAll(_loadWorkSans);

  for (final Brightness brightness in Brightness.values) {
    testWidgets('component gallery golden (${brightness.name})', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(390, 1800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: PiggyTheme.light(),
          darkTheme: PiggyTheme.dark(),
          themeMode: brightness == Brightness.dark
              ? ThemeMode.dark
              : ThemeMode.light,
          builder: (BuildContext context, Widget? child) => MediaQuery(
            // Reduced motion keeps the skeleton static for a stable golden.
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: PiggyDesignScope(child: child!),
          ),
          home: const ComponentGallery(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));

      expect(tester.takeException(), isNull);
      expect(find.text('Component gallery'), findsOneWidget);
      expect(
        Theme.of(tester.element(find.byType(ComponentGallery))).brightness,
        brightness,
      );

      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/component_gallery_${brightness.name}.png'),
      );
    });
  }
}
