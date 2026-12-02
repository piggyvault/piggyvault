import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:piggy_flutter/screens/home/bottom_bar_view.dart';
import 'package:piggy_flutter/screens/home/home_screen.dart';
import 'package:piggy_flutter/screens/home/side_bar_view.dart';
import 'package:piggy_flutter/utils/adaptive_layout.dart';

void main() {
  testWidgets('side rail renders four tabs and an add button', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: SizedBox(
          height: 400,
          child: SideBarView(
            side: VerticalControlsSide.right,
            tabIconsList: _tabIcons(),
            changeIndex: (_) {},
            addClick: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(TabIcons), findsNWidgets(4));
    expect(find.byTooltip('Overview'), findsOneWidget);
    expect(find.byTooltip('Transactions'), findsOneWidget);
    expect(find.byTooltip('Accounts'), findsOneWidget);
    expect(find.byTooltip('Profile'), findsOneWidget);
    expect(find.bySemanticsLabel('Overview'), findsOneWidget);
    expect(find.bySemanticsLabel('Transactions'), findsOneWidget);
    expect(find.bySemanticsLabel('Accounts'), findsOneWidget);
    expect(find.bySemanticsLabel('Profile'), findsOneWidget);
    expect(find.byType(AddButton), findsOneWidget);
    expect(find.byType(GlassIconButton), findsOneWidget);
    expect(find.byType(GlassContainer), findsOneWidget);
  });

  testWidgets('side rail supports tab data without explicit labels', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: SizedBox(
          height: 400,
          child: SideBarView(
            side: VerticalControlsSide.right,
            tabIconsList: List.generate(
              4,
              (index) => TabIconData(index: index, iconData: Icons.home),
            ),
            changeIndex: (_) {},
            addClick: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byTooltip('Overview'), findsOneWidget);
    expect(find.byTooltip('Transactions'), findsOneWidget);
    expect(find.byTooltip('Accounts'), findsOneWidget);
    expect(find.byTooltip('Profile'), findsOneWidget);
  });

  testWidgets('bottom tabs use a liquid glass surface and remain interactive', (
    tester,
  ) async {
    final changedIndices = <int>[];
    var addClickCount = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: SizedBox(
          height: 400,
          child: BottomBarView(
            tabIconsList: _tabIcons(),
            changeIndex: changedIndices.add,
            addClick: () => addClickCount++,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(GlassContainer), findsOneWidget);
    expect(find.byType(TabIcons), findsNWidgets(4));
    expect(find.byType(GlassIconButton), findsOneWidget);

    await tester.tap(find.byType(TabIcons).at(2));
    await tester.pumpAndSettle();
    expect(changedIndices, [2]);

    await tester.tap(find.byTooltip('Add new transaction'));
    expect(addClickCount, 1);
  });

  testWidgets('tapping add invokes addClick', (tester) async {
    var addClickCount = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: SizedBox(
          height: 400,
          child: SideBarView(
            side: VerticalControlsSide.left,
            tabIconsList: _tabIcons(),
            changeIndex: (_) {},
            addClick: () => addClickCount++,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(CupertinoIcons.add));
    expect(addClickCount, 1);
  });

  testWidgets('tapping a tab invokes changeIndex with its index', (
    tester,
  ) async {
    final changedIndices = <int>[];
    await tester.pumpWidget(
      MaterialApp(
        home: SizedBox(
          height: 400,
          child: SideBarView(
            side: VerticalControlsSide.right,
            tabIconsList: _tabIcons(),
            changeIndex: changedIndices.add,
            addClick: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(TabIcons).at(2));
    await tester.pumpAndSettle();

    expect(changedIndices, [2]);
  });
}

List<TabIconData> _tabIcons() => [
  TabIconData(
    index: 0,
    isSelected: true,
    iconData: Icons.home,
    label: 'Overview',
  ),
  TabIconData(index: 1, iconData: Icons.receipt, label: 'Transactions'),
  TabIconData(index: 2, iconData: Icons.account_balance, label: 'Accounts'),
  TabIconData(index: 3, iconData: Icons.person, label: 'Profile'),
];
