import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:piggy_flutter/design_system/design_system.dart';

Widget _host(Widget child, {Brightness brightness = Brightness.light}) {
  return MaterialApp(
    theme: PiggyTheme.light(),
    darkTheme: PiggyTheme.dark(),
    themeMode: brightness == Brightness.dark ? ThemeMode.dark : ThemeMode.light,
    builder: (BuildContext context, Widget? child) =>
        PiggyDesignScope(child: child!),
    home: Scaffold(body: child),
  );
}

Widget _scrollable(Widget child) => ListView(children: <Widget>[child]);

final Map<String, Widget Function()> _components = <String, Widget Function()>{
  'PiggyCard': () => _scrollable(const PiggyCard(child: Text('Card body'))),
  'PiggySection': () => _scrollable(
    const PiggySection(
      header: 'Header',
      footer: 'Footer',
      children: <Widget>[
        PiggyListTile(title: Text('Row 1')),
        PiggyListTile(title: Text('Row 2')),
      ],
    ),
  ),
  'PiggyListTile': () => _scrollable(
    const PiggyListTile(
      leading: Icon(Icons.wallet),
      title: Text('Title'),
      subtitle: Text('Subtitle'),
      trailing: PiggyAmountText('12.00'),
    ),
  ),
  'PiggyAmountText': () => _scrollable(
    const PiggyAmountText('1,000.00', type: PiggyAmountType.income),
  ),
  'PiggyTextField': () =>
      _scrollable(const PiggyTextField(label: 'Label', hint: 'Hint')),
  'PiggyDropdown': () => _scrollable(
    PiggyDropdown<String>(
      label: 'Account',
      value: 'A',
      items: const <String>['A', 'B'],
      itemLabel: (String item) => item,
      onChanged: (_) {},
    ),
  ),
  'PiggySegmentedControl': () => _scrollable(
    PiggySegmentedControl<int>(
      selected: 1,
      onChanged: (_) {},
      segments: const <PiggySegment<int>>[
        PiggySegment<int>(value: 0, label: 'Zero'),
        PiggySegment<int>(value: 1, label: 'One'),
      ],
    ),
  ),
  'PiggySearchBar': () => _scrollable(const PiggySearchBar()),
  'PiggyEmptyState': () => const PiggyEmptyState(title: 'Nothing here'),
  'PiggyErrorState': () => PiggyErrorState(onRetry: () {}),
  'PiggySkeleton': () => _scrollable(
    const PiggySkeleton(child: PiggyListTile(title: Text('Loading row'))),
  ),
  'PiggyAddButton': () => Center(
    child: PiggyAddButton(tooltip: 'Add', onPressed: () {}),
  ),
  'PiggyNavBar': () => Align(
    alignment: Alignment.bottomCenter,
    child: PiggyNavBar(
      selectedIndex: 0,
      onDestinationSelected: (_) {},
      destinations: const <PiggyNavDestination>[
        PiggyNavDestination(icon: Icons.home, label: 'Home'),
        PiggyNavDestination(icon: Icons.settings, label: 'Settings'),
      ],
    ),
  ),
  'PiggyNavRail': () => Center(
    child: PiggyNavRail(
      selectedIndex: 0,
      onDestinationSelected: (_) {},
      addTooltip: 'Add',
      onAddPressed: () {},
      destinations: const <PiggyNavDestination>[
        PiggyNavDestination(icon: Icons.home, label: 'Home'),
        PiggyNavDestination(icon: Icons.settings, label: 'Settings'),
      ],
    ),
  ),
};

void main() {
  for (final Brightness brightness in Brightness.values) {
    group('${brightness.name} theme', () {
      for (final MapEntry<String, Widget Function()> entry
          in _components.entries) {
        testWidgets('${entry.key} renders', (WidgetTester tester) async {
          await tester.pumpWidget(_host(entry.value(), brightness: brightness));
          await tester.pump(const Duration(milliseconds: 100));
          expect(tester.takeException(), isNull);
          expect(
            Theme.of(tester.element(find.byType(Scaffold).first)).brightness,
            brightness,
          );
        });
      }

      testWidgets('PiggyScaffold renders title, search and slivers', (
        WidgetTester tester,
      ) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: PiggyTheme.light(),
            darkTheme: PiggyTheme.dark(),
            themeMode: brightness == Brightness.dark
                ? ThemeMode.dark
                : ThemeMode.light,
            builder: (BuildContext context, Widget? child) =>
                PiggyDesignScope(child: child!),
            home: PiggyScaffold(
              title: 'Accounts',
              onRefresh: () async {},
              searchBar: const PiggySearchBar(),
              actions: <Widget>[
                IconButton(onPressed: () {}, icon: const Icon(Icons.add)),
              ],
              slivers: const <Widget>[
                SliverToBoxAdapter(child: Text('Sliver content')),
              ],
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 100));
        expect(tester.takeException(), isNull);
        expect(find.text('Accounts'), findsOneWidget);
        expect(find.text('Sliver content'), findsOneWidget);
        expect(find.byType(RefreshIndicator), findsOneWidget);
        final Scaffold scaffold = tester.widget(find.byType(Scaffold));
        expect(
          scaffold.backgroundColor,
          brightness == Brightness.dark
              ? PiggyTokens.dark.canvas
              : PiggyTokens.light.canvas,
        );
      });

      testWidgets('PiggyAmountText uses semantic colors', (
        WidgetTester tester,
      ) async {
        final PiggyTokens tokens = brightness == Brightness.dark
            ? PiggyTokens.dark
            : PiggyTokens.light;
        await tester.pumpWidget(
          _host(
            const Column(
              children: <Widget>[
                PiggyAmountText('+10', type: PiggyAmountType.income),
                PiggyAmountText('-10', type: PiggyAmountType.expense),
                PiggyAmountText('10', type: PiggyAmountType.transfer),
                PiggyAmountText('0'),
              ],
            ),
            brightness: brightness,
          ),
        );

        TextStyle styleOf(String text) =>
            tester.widget<Text>(find.text(text)).style!;

        expect(styleOf('+10').color, tokens.income);
        expect(styleOf('-10').color, tokens.expense);
        expect(styleOf('10').color, tokens.transfer);
        final BuildContext context = tester.element(find.text('0'));
        expect(styleOf('0').color, Theme.of(context).colorScheme.onSurface);
        expect(
          styleOf('+10').fontFeatures,
          contains(const FontFeature.tabularFigures()),
        );
        expect(
          find.ancestor(of: find.text('+10'), matching: find.byType(FittedBox)),
          findsOneWidget,
        );
      });
    });
  }

  testWidgets('PiggySearchBar uses GlassSearchBar and reports input changes', (
    WidgetTester tester,
  ) async {
    final SemanticsHandle semantics = tester.ensureSemantics();
    String? query;
    bool canceled = false;
    await tester.pumpWidget(
      _host(
        PiggySearchBar(
          onChanged: (String value) => query = value,
          onCancel: () => canceled = true,
        ),
      ),
    );

    expect(find.byType(GlassSearchBar), findsOneWidget);
    expect(
      tester.widget<GlassSearchBar>(find.byType(GlassSearchBar)).height,
      PiggySearchBar.minHeight,
    );

    await tester.enterText(find.byType(EditableText), 'budget');
    await tester.pump(const Duration(milliseconds: 300));
    expect(query, 'budget');
    expect(find.byIcon(CupertinoIcons.clear_circled_solid), findsOneWidget);
    expect(find.byType(GlassButton), findsOneWidget);

    tester.semantics.tap(find.semantics.byLabel('Clear'));
    await tester.pump();
    expect(query, '');

    tester.semantics.tap(find.semantics.byLabel('Cancel'));
    await tester.pump();
    expect(canceled, isTrue);
    expect(query, '');
    semantics.dispose();
  });

  test('PiggyAmountText.typeForValue maps signs', () {
    expect(PiggyAmountText.typeForValue(5), PiggyAmountType.income);
    expect(PiggyAmountText.typeForValue(-5), PiggyAmountType.expense);
    expect(PiggyAmountText.typeForValue(0), PiggyAmountType.neutral);
  });

  testWidgets('PiggyErrorState retry invokes the callback', (
    WidgetTester tester,
  ) async {
    int retries = 0;
    await tester.pumpWidget(
      _host(PiggyErrorState(message: 'Failed', onRetry: () => retries++)),
    );
    expect(find.text('Something went wrong'), findsOneWidget);
    expect(find.text('Failed'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pump();
    expect(retries, 1);
  });

  testWidgets('PiggyEmptyState action invokes the callback', (
    WidgetTester tester,
  ) async {
    int taps = 0;
    await tester.pumpWidget(
      _host(
        PiggyEmptyState(
          title: 'Empty',
          actionLabel: 'Add',
          onAction: () => taps++,
        ),
      ),
    );
    await tester.tap(find.text('Add'));
    expect(taps, 1);
  });

  testWidgets('PiggyNavBar reports the selected destination', (
    WidgetTester tester,
  ) async {
    int? selected;
    await tester.pumpWidget(
      _host(
        Align(
          alignment: Alignment.bottomCenter,
          child: PiggyNavBar(
            selectedIndex: 0,
            onDestinationSelected: (int index) => selected = index,
            destinations: const <PiggyNavDestination>[
              PiggyNavDestination(icon: Icons.home, label: 'Home'),
              PiggyNavDestination(icon: Icons.settings, label: 'Settings'),
            ],
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    // The glass tab bar paints each label twice (base + lens layer).
    await tester.tap(find.text('Settings').first);
    await tester.pump(const Duration(milliseconds: 500));
    expect(selected, 1);
  });

  testWidgets('PiggySegmentedControl reports the selected value', (
    WidgetTester tester,
  ) async {
    String? selected;
    await tester.pumpWidget(
      _host(
        Center(
          child: PiggySegmentedControl<String>(
            selected: 'a',
            onChanged: (String value) => selected = value,
            segments: const <PiggySegment<String>>[
              PiggySegment<String>(value: 'a', label: 'Alpha'),
              PiggySegment<String>(value: 'b', label: 'Beta'),
            ],
          ),
        ),
      ),
    );
    await tester.tap(find.text('Beta'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(selected, 'b');
  });

  testWidgets('PiggyAddButton exposes its tooltip and action', (
    WidgetTester tester,
  ) async {
    bool pressed = false;
    await tester.pumpWidget(
      _host(
        Center(
          child: PiggyAddButton(
            tooltip: 'Add item',
            onPressed: () => pressed = true,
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

  testWidgets('primary PiggyIconButton uses theme-tinted prominent glass', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _host(
        PiggyIconButton(
          icon: const Icon(Icons.check),
          onPressed: () {},
          style: PiggyButtonStyle.primary,
        ),
      ),
    );

    final GlassIconButton button = tester.widget<GlassIconButton>(
      find.byType(GlassIconButton),
    );
    final Color primary = Theme.of(tester.element(find.byType(GlassIconButton)))
        .colorScheme
        .primary;
    expect(button.style, GlassButtonStyle.prominent);
    expect(button.surfaceStyle, GlassSurfaceStyle.glass);
    expect(button.tintColor, primary);
    expect(
      button.iconColor,
      Theme.of(tester.element(find.byType(GlassIconButton)))
          .colorScheme
          .onPrimary,
    );
  });

  testWidgets('PiggyButton renders as glass and dispatches its action', (
    WidgetTester tester,
  ) async {
    bool pressed = false;
    await tester.pumpWidget(
      _host(
        Center(
          child: PiggyButton(
            onPressed: () => pressed = true,
            label: 'Save changes',
            child: const Text('Save changes'),
          ),
        ),
      ),
    );
    final GlassButton button = tester.widget<GlassButton>(
      find.byType(GlassButton),
    );
    expect(button.shape, isA<LiquidRoundedSuperellipse>());
    expect(
      (button.shape as LiquidRoundedSuperellipse).borderRadius,
      PiggyTokens.light.radii.card,
    );
    expect(button.style, GlassButtonStyle.prominent);
    expect(button.surfaceStyle, GlassSurfaceStyle.glass);
    expect(
      button.tintColor,
      Theme.of(tester.element(find.byType(GlassButton))).colorScheme.primary,
    );
    final BuildContext textContext = tester.element(find.text('Save changes'));
    expect(
      DefaultTextStyle.of(textContext).style.color,
      Theme.of(textContext).colorScheme.onPrimary,
    );
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    expect(pressed, isTrue);
  });

  for (final (String label, bool expected) in <(String, bool)>[
    ('Delete', true),
    ('Keep', false),
  ]) {
    testWidgets('PiggyConfirmDialog returns $expected for "$label"', (
      WidgetTester tester,
    ) async {
      bool? result;
      await tester.pumpWidget(
        _host(
          Builder(
            builder: (BuildContext context) => TextButton(
              onPressed: () async {
                result = await PiggyConfirmDialog.show(
                  context,
                  title: 'Delete?',
                  message: 'This cannot be undone.',
                  confirmLabel: 'Delete',
                  cancelLabel: 'Keep',
                  destructive: true,
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.text('Delete?'), findsOneWidget);
      expect(find.text('This cannot be undone.'), findsOneWidget);

      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      expect(result, expected);
      expect(find.text('Delete?'), findsNothing);
    });
  }

  testWidgets('PiggySheet.show presents content and returns the pop value', (
    WidgetTester tester,
  ) async {
    String? result;
    await tester.pumpWidget(
      _host(
        Builder(
          builder: (BuildContext context) => TextButton(
            onPressed: () async {
              result = await PiggySheet.show<String>(
                context: context,
                title: 'Pick one',
                builder: (BuildContext sheetContext) => TextButton(
                  onPressed: () => Navigator.of(sheetContext).pop('picked'),
                  child: const Text('Choose'),
                ),
              );
            },
            child: const Text('Open'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('Pick one'), findsOneWidget);

    await tester.tap(find.text('Choose'));
    await tester.pumpAndSettle();
    expect(result, 'picked');
    expect(find.text('Pick one'), findsNothing);
  });

  testWidgets('PiggyToast shows a message and dismisses itself', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _host(
        Builder(
          builder: (BuildContext context) => TextButton(
            onPressed: () => PiggyToast.show(
              context,
              message: 'Saved',
              type: PiggyToastType.success,
              duration: const Duration(seconds: 1),
            ),
            child: const Text('Toast'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Toast'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Saved'), findsOneWidget);
    expect(
      tester.widget<Text>(find.text('Saved')).style?.decoration,
      TextDecoration.none,
    );

    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('Saved'), findsNothing);
  });

  testWidgets('PiggyToast can be dismissed early', (WidgetTester tester) async {
    late void Function() dismiss;
    await tester.pumpWidget(
      _host(
        Builder(
          builder: (BuildContext context) => TextButton(
            onPressed: () => dismiss = PiggyToast.show(
              context,
              message: 'Saved',
              duration: const Duration(minutes: 1),
            ),
            child: const Text('Toast'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Toast'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Saved'), findsOneWidget);

    dismiss();
    await tester.pumpAndSettle();
    expect(find.text('Saved'), findsNothing);
  });
}
