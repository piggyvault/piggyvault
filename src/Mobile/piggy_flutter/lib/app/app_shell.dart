import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:piggy_flutter/app/routes.dart';
import 'package:piggy_flutter/design_system/design_system.dart';
import 'package:piggy_flutter/screens/home/side_bar_view.dart';
import 'package:piggy_flutter/utils/adaptive_layout.dart';

/// Branch indexes of the [StatefulShellRoute] hosted by [AppShell].
abstract final class AppShellBranch {
  static const int overview = 0;
  static const int transactions = 1;
  static const int accounts = 2;
  static const int profile = 3;
}

/// Persistent chrome around the four primary tabs.
///
/// Compact layouts show a bottom [PiggyNavBar] with a contextual
/// [PiggyAddButton]. When the window reserves a vertical control strip
/// ([AdaptiveLayout.verticalControlsSide]) the [SideBarView] rail is used
/// instead, floating in the [SideStripPortal] when the strip is wide enough.
class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  /// Height reserved below tab content for the compact bottom bar.
  static const double bottomBarHeight = 82;

  static const List<PiggyNavDestination> destinations = <PiggyNavDestination>[
    PiggyNavDestination(
      icon: Icons.space_dashboard_outlined,
      selectedIcon: Icons.space_dashboard,
      label: 'Overview',
    ),
    PiggyNavDestination(
      icon: Icons.receipt_long_outlined,
      selectedIcon: Icons.receipt_long,
      label: 'Transactions',
    ),
    PiggyNavDestination(
      icon: Icons.account_balance_outlined,
      selectedIcon: Icons.account_balance,
      label: 'Accounts',
    ),
    PiggyNavDestination(
      icon: Icons.person_outline,
      selectedIcon: Icons.person,
      label: 'Profile',
    ),
  ];

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  StatefulNavigationShell get navigationShell => widget.navigationShell;

  int get _currentIndex => navigationShell.currentIndex;

  bool get _isAccountsTab => _currentIndex == AppShellBranch.accounts;

  String get _addActionLabel =>
      _isAccountsTab ? 'Add new account' : 'Add new transaction';

  void _onAddClick(BuildContext context) {
    if (_isAccountsTab) {
      context.push(Routes.newAccount);
      return;
    }
    context.push(Routes.newTransaction);
  }

  void _onChangeIndex(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final controlsSide = AdaptiveLayout.verticalControlsSide(context);

    return ColoredBox(
      color: PiggyTokens.of(context).canvas,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: _buildBody(context, controlsSide),
      ),
    );
  }

  Widget _buildBody(BuildContext context, VerticalControlsSide? controlsSide) {
    if (controlsSide == null) {
      return Stack(
        children: <Widget>[
          BottomBarInset(
            height: AppShell.bottomBarHeight,
            child: navigationShell,
          ),
          Positioned(left: 0, right: 0, bottom: 0, child: _bottomBar(context)),
        ],
      );
    }
    if (AdaptiveLayout.sideStripWidth(context, controlsSide) >=
        AdaptiveLayout.minSideStripWidth) {
      return Stack(
        children: <Widget>[
          BottomBarInset(height: 0, child: navigationShell),
          SideStripPortal(
            side: controlsSide,
            child: _sideBar(context, controlsSide, floating: true),
          ),
        ],
      );
    }
    return _sideLayout(context, controlsSide);
  }

  Widget _bottomBar(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);

    return Padding(
      padding: EdgeInsets.only(left: padding.left, right: padding.right),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: <Widget>[
          Expanded(
            child: PiggyNavBar(
              destinations: AppShell.destinations,
              selectedIndex: _currentIndex,
              onDestinationSelected: _onChangeIndex,
            ),
          ),
          SafeArea(
            top: false,
            left: false,
            right: false,
            child: Padding(
              padding: const EdgeInsets.only(right: 16, bottom: 23),
              child: PiggyAddButton(
                tooltip: _addActionLabel,
                onPressed: () => _onAddClick(context),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sideBar(
    BuildContext context,
    VerticalControlsSide controlsSide, {
    bool floating = false,
  }) {
    return SideBarView(
      side: controlsSide,
      destinations: AppShell.destinations,
      selectedIndex: _currentIndex,
      addClick: () => _onAddClick(context),
      addTooltip: _addActionLabel,
      changeIndex: _onChangeIndex,
      floating: floating,
    );
  }

  Widget _sideLayout(BuildContext context, VerticalControlsSide controlsSide) {
    final mediaQuery = MediaQuery.of(context);
    final tabBodyMediaQuery = mediaQuery.copyWith(
      size: Size(
        (mediaQuery.size.width - SideBarView.width)
            .clamp(0, double.infinity)
            .toDouble(),
        mediaQuery.size.height,
      ),
    );
    final sideBar = _sideBar(context, controlsSide);
    final page = Expanded(
      child: BottomBarInset(
        height: 0,
        child: MediaQuery(data: tabBodyMediaQuery, child: navigationShell),
      ),
    );

    return Row(
      children: controlsSide == VerticalControlsSide.left
          ? <Widget>[sideBar, page]
          : <Widget>[page, sideBar],
    );
  }
}
