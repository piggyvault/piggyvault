import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:piggy_flutter/app/app_shell.dart';
import 'package:piggy_flutter/design_system/design_system.dart';
import 'package:piggy_flutter/screens/home/side_bar_view.dart';
import 'package:piggy_flutter/utils/adaptive_layout.dart';

Widget _sideBar({
  VerticalControlsSide side = VerticalControlsSide.right,
  int selectedIndex = 0,
  ValueChanged<int>? changeIndex,
  VoidCallback? addClick,
  bool floating = false,
}) {
  return MaterialApp(
    theme: PiggyTheme.light(),
    home: SizedBox(
      height: 400,
      child: SideBarView(
        side: side,
        destinations: AppShell.destinations,
        selectedIndex: selectedIndex,
        changeIndex: changeIndex ?? (_) {},
        addClick: addClick ?? () {},
        floating: floating,
      ),
    ),
  );
}

const List<String> _labels = <String>[
  'Overview',
  'Transactions',
  'Accounts',
  'Profile',
];

void main() {
  testWidgets('side rail renders four tabs and an add button', (tester) async {
    await tester.pumpWidget(_sideBar());
    await tester.pumpAndSettle();

    expect(find.byType(PiggyNavRail), findsOneWidget);
    for (final String label in _labels) {
      expect(find.byTooltip(label), findsOneWidget);
      expect(find.bySemanticsLabel(label), findsOneWidget);
    }
    expect(find.byType(PiggyAddButton), findsOneWidget);
    expect(find.byType(GlassIconButton), findsOneWidget);
    expect(find.byType(GlassContainer), findsOneWidget);
  });

  testWidgets('side rail marks only the selected tab as selected', (
    tester,
  ) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    await tester.pumpWidget(_sideBar(selectedIndex: 2));
    await tester.pumpAndSettle();

    for (int index = 0; index < _labels.length; index++) {
      expect(
        tester.getSemantics(find.bySemanticsLabel(_labels[index])),
        isSemantics(
          label: _labels[index],
          isButton: true,
          isSelected: index == 2,
          hasSelectedState: true,
          hasTapAction: true,
        ),
      );
    }
    expect(find.byIcon(Icons.account_balance), findsOneWidget);
    expect(find.byIcon(Icons.space_dashboard_outlined), findsOneWidget);
    handle.dispose();
  });

  testWidgets('floating side rail renders without layout errors', (
    tester,
  ) async {
    await tester.pumpWidget(_sideBar(floating: true));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    for (final String label in _labels) {
      expect(find.byTooltip(label), findsOneWidget);
    }
  });

  testWidgets('tapping add invokes addClick', (tester) async {
    var addClickCount = 0;
    await tester.pumpWidget(
      _sideBar(
        side: VerticalControlsSide.left,
        addClick: () => addClickCount++,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(CupertinoIcons.add));
    expect(addClickCount, 1);
    await tester.tap(find.byTooltip('Add new transaction'));
    expect(addClickCount, 2);
  });

  testWidgets('tapping a tab invokes changeIndex with its index', (
    tester,
  ) async {
    final changedIndices = <int>[];
    await tester.pumpWidget(_sideBar(changeIndex: changedIndices.add));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Accounts'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Profile'));
    await tester.pumpAndSettle();

    expect(changedIndices, [2, 3]);
  });

  testWidgets('bottom tabs use a liquid glass bar and remain interactive', (
    tester,
  ) async {
    final changedIndices = <int>[];
    var addClickCount = 0;

    await tester.pumpWidget(
      MaterialApp(
        theme: PiggyTheme.light(),
        home: Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                Expanded(
                  child: PiggyNavBar(
                    destinations: AppShell.destinations,
                    selectedIndex: 0,
                    onDestinationSelected: changedIndices.add,
                  ),
                ),
                PiggyAddButton(
                  tooltip: 'Add new transaction',
                  onPressed: () => addClickCount++,
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(GlassTabBar), findsOneWidget);
    expect(find.byType(GlassIconButton), findsOneWidget);

    await tester.tap(find.text('Accounts'));
    await tester.pumpAndSettle();
    expect(changedIndices, [2]);

    await tester.tap(find.byTooltip('Add new transaction'));
    expect(addClickCount, 1);
  });
}
