import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_font_icons/flutter_font_icons.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';
import 'package:piggy_flutter/blocs/transaction/transaction.dart';
import 'package:piggy_flutter/blocs/transaction_detail/bloc.dart';
import 'package:piggy_flutter/models/models.dart';
import 'package:piggy_flutter/screens/account/account_form.dart';
import 'package:piggy_flutter/screens/account/account_list.dart';
import 'package:piggy_flutter/screens/home/overview_screen.dart';
import 'package:piggy_flutter/screens/home/recent_transactions.dart';
import 'package:piggy_flutter/screens/home/user_screen.dart';
import 'package:piggy_flutter/screens/transaction/transaction_detail.dart';
import 'package:piggy_flutter/screens/transaction/transaction_form.dart';
import 'package:piggy_flutter/theme/piggy_app_theme.dart';
import 'package:piggy_flutter/utils/adaptive_layout.dart';
import 'package:piggy_flutter/utils/common.dart';
import 'package:piggy_flutter/widgets/common/common.dart';

import 'bottom_bar_view.dart';
import 'side_bar_view.dart';

class TabIconData {
  TabIconData({
    this.index = 0,
    this.isSelected = false,
    this.iconData,
    String? label,
    this.animationController,
  }) : _label = label;

  bool isSelected;
  int index;
  IconData? iconData;
  final String? _label;

  String get label =>
      _label ??
      switch (index) {
        0 => 'Overview',
        1 => 'Transactions',
        2 => 'Accounts',
        3 => 'Profile',
        _ => 'Tab',
      };

  AnimationController? animationController;

  static List<TabIconData> tabIconsList = <TabIconData>[
    TabIconData(
      iconData: MaterialCommunityIcons.desktop_mac_dashboard,
      index: 0,
      isSelected: true,
      label: 'Overview',
      animationController: null,
    ),
    TabIconData(
      iconData: Icons.receipt_long,
      index: 1,
      isSelected: false,
      label: 'Transactions',
      animationController: null,
    ),
    TabIconData(
      iconData: MaterialCommunityIcons.bank,
      index: 2,
      isSelected: false,
      label: 'Accounts',
      animationController: null,
    ),
    TabIconData(
      iconData: MaterialCommunityIcons.account,
      index: 3,
      isSelected: false,
      label: 'Profile',
      animationController: null,
    ),
  ];
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key, this.startpage = StartPage.Dashboard})
    : super(key: key);

  final StartPage startpage;

  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  AnimationController? animationController;

  List<TabIconData> tabIconsList = TabIconData.tabIconsList;
  int _selectedNavIndex = 0;

  Widget tabBody = Container(color: PiggyAppTheme.background);

  static const platform = const MethodChannel('app.channel.shared.data');
  String dataShared = "No data";

  @override
  void initState() {
    super.initState();

    for (TabIconData tab in tabIconsList) {
      tab.isSelected = false;
    }

    animationController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );

    _selectedNavIndex = widget.startpage.tabIndex;
    tabIconsList[_selectedNavIndex].isSelected = true;
    tabBody = switch (widget.startpage) {
      StartPage.Overview || StartPage.Dashboard => OverviewScreen(
        animationController: animationController,
      ),
      StartPage.Recent => RecentTransactionsPage(
        animationController: animationController,
      ),
      StartPage.Accounts => AccountListPage(
        animationController: animationController,
      ),
    };

    initPlatformState();

    getSharedText();
  }

  @override
  Widget build(BuildContext context) {
    final controlsSide = AdaptiveLayout.verticalControlsSide(context);

    return Container(
      color: PiggyAppTheme.background,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: FutureBuilder<bool>(
          future: getData(),
          builder: (BuildContext context, AsyncSnapshot<bool> snapshot) {
            if (!snapshot.hasData) {
              return const SizedBox();
            } else {
              if (controlsSide == null) {
                return Stack(
                  children: <Widget>[
                    BottomBarInset(height: 62, child: tabBody),
                    bottomBar(),
                  ],
                );
              }
              if (AdaptiveLayout.sideStripWidth(context, controlsSide) >=
                  AdaptiveLayout.minSideStripWidth) {
                return Stack(
                  children: [
                    BottomBarInset(height: 0, child: tabBody),
                    SideStripPortal(
                      side: controlsSide,
                      child: SideBarView(
                        side: controlsSide,
                        tabIconsList: tabIconsList,
                        addClick: _onAddClick,
                        addTooltip: _addActionLabel,
                        changeIndex: _onChangeIndex,
                        floating: true,
                      ),
                    ),
                  ],
                );
              }
              return _sideLayout(controlsSide);
            }
          },
        ),
        drawer: CommonDrawer(animationController: animationController),
      ),
    );
  }

  Widget _sideLayout(VerticalControlsSide controlsSide) {
    final mediaQuery = MediaQuery.of(context);
    final tabBodyMediaQuery = mediaQuery.copyWith(
      size: Size(
        (mediaQuery.size.width - SideBarView.width)
            .clamp(0, double.infinity)
            .toDouble(),
        mediaQuery.size.height,
      ),
    );
    final sideBar = SideBarView(
      side: controlsSide,
      tabIconsList: tabIconsList,
      addClick: _onAddClick,
      addTooltip: _addActionLabel,
      changeIndex: _onChangeIndex,
    );
    final page = Expanded(
      child: BottomBarInset(
        height: 0,
        child: MediaQuery(data: tabBodyMediaQuery, child: tabBody),
      ),
    );

    return Row(
      children: controlsSide == VerticalControlsSide.left
          ? <Widget>[sideBar, page]
          : <Widget>[page, sideBar],
    );
  }

  @override
  void dispose() {
    animationController!.dispose();
    super.dispose();
  }

  Future<void> getSharedText() async {
    try {
      final sharedData = await platform.invokeMethod<String>('getSharedText');
      if (sharedData == null || !mounted) return;

      await Navigator.of(context).push(
        transactionFormRoute<DismissDialogAction>(
          builder: (_) => TransactionFormPage(
            transactionsBloc: BlocProvider.of<TransactionBloc>(context),
            description: sharedData,
          ),
        ),
      );
    } on MissingPluginException {
      return;
    }
  }

  Future<void> initPlatformState() async {
    if (!mounted) return;

    OneSignal.Notifications.addClickListener((event) {
      final Map<String, dynamic>? transactionData =
          event.notification.additionalData;
      if (transactionData == null) return;

      try {
        final Transaction transaction = Transaction(
          id: transactionData['TransactionId'],
          transactionTime: transactionData['TransactionTime'],
          description: transactionData['Description'],
          amount: double.tryParse(transactionData['Amount']),
          categoryName: transactionData['CategoryName'],
          creatorUserName: transactionData['CreatorUserName'],
          accountName: transactionData['AccountName'],
        );
        // TODO(abhith): get data from Id rather than sending over notification

        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (BuildContext context) => TransactionDetailPage(
              transaction: transaction,
              transactionDetailBloc: BlocProvider.of<TransactionDetailBloc>(
                context,
              ),
            ),
            fullscreenDialog: true,
          ),
        );
      } catch (e) {
        debugPrint(e.toString());
      }
    });
  }

  Future<bool> getData() async {
    await Future<dynamic>.delayed(const Duration(milliseconds: 200));
    return true;
  }

  void _onAddClick() {
    if (_selectedNavIndex == 2) {
      Navigator.of(context).push(
        MaterialPageRoute<DismissDialogAction>(
          builder: (_) => const AccountFormScreen(title: 'Add Account'),
        ),
      );
      return;
    }
    Navigator.of(context).push(
      transactionFormRoute<DismissDialogAction>(
        builder: (_) => TransactionFormPage(
          transactionsBloc: BlocProvider.of<TransactionBloc>(context),
        ),
      ),
    );
  }

  String get _addActionLabel =>
      _selectedNavIndex == 2 ? 'Add new account' : 'Add new transaction';

  void _onChangeIndex(int index) {
    if (index == 0) {
      animationController!.reverse().then<dynamic>((data) {
        if (!mounted) {
          return;
        }
        setState(() {
          tabBody = OverviewScreen(animationController: animationController);
          _selectedNavIndex = index;
        });
      });
    } else if (index == 1) {
      animationController!.reverse().then<dynamic>((data) {
        if (!mounted) {
          return;
        }
        setState(() {
          tabBody = RecentTransactionsPage(
            animationController: animationController,
          );
          _selectedNavIndex = index;
        });
      });
    } else if (index == 2) {
      animationController!.reverse().then<dynamic>((data) {
        if (!mounted) {
          return;
        }
        setState(() {
          tabBody = AccountListPage(animationController: animationController);
          _selectedNavIndex = index;
        });
      });
    } else if (index == 3) {
      animationController!.reverse().then<dynamic>((data) {
        if (!mounted) {
          return;
        }
        setState(() {
          tabBody = UserScreen(animationController: animationController);
          _selectedNavIndex = index;
        });
      });
    }
  }

  Widget bottomBar() {
    return Column(
      children: <Widget>[
        const Expanded(child: SizedBox()),
        BottomBarView(
          tabIconsList: tabIconsList,
          addClick: _onAddClick,
          addTooltip: _addActionLabel,
          changeIndex: _onChangeIndex,
        ),
      ],
    );
  }
}
