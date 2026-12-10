import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:piggy_flutter/app/routes.dart';
import 'package:piggy_flutter/blocs/accounts/accounts.dart';
import 'package:piggy_flutter/design_system/design_system.dart';
import 'package:piggy_flutter/models/account.dart';
import 'package:piggy_flutter/screens/account/account_group_list.dart';
import 'package:piggy_flutter/widgets/tab_page.dart';

/// The Accounts tab: the user's and the family's accounts, driven by
/// [AccountsBloc].
class AccountListPage extends StatelessWidget {
  const AccountListPage({super.key});

  static final List<Account> _placeholderAccounts = <Account>[
    for (int index = 0; index < 3; index++)
      Account(null, 'Account name', 'Account type', r'$', 1000, 'USD', false),
  ];

  static void _reload(BuildContext context) =>
      context.read<AccountsBloc>().add(LoadAccounts());

  static Future<void> _refresh(BuildContext context) {
    final AccountsBloc bloc = context.read<AccountsBloc>();
    bloc.add(LoadAccounts());
    return waitForState<AccountsState>(
      bloc.stream,
      (AccountsState state) => state is! AccountsLoading,
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AccountsBloc, AccountsState>(
      builder: (BuildContext context, AccountsState state) {
        return PiggyScaffold(
          title: 'Accounts',
          onRefresh: () => _refresh(context),
          slivers: <Widget>[..._body(context, state), const TabBottomSpacer()],
        );
      },
    );
  }

  List<Widget> _body(BuildContext context, AccountsState state) {
    if (state is AccountsLoaded) {
      final List<Widget> groups = <Widget>[
        if (state.userAccounts?.isNotEmpty ?? false)
          AccountGroupList(
            accounts: state.userAccounts!,
            title: 'Your Accounts',
          ),
        if (state.familyAccounts?.isNotEmpty ?? false)
          AccountGroupList(
            accounts: state.familyAccounts!,
            title: 'Family Accounts',
          ),
      ];
      if (groups.isEmpty) {
        return <Widget>[
          SliverFillRemaining(
            hasScrollBody: false,
            child: PiggyEmptyState(
              title: 'No accounts yet',
              message: 'Add an account to start tracking its balance.',
              icon: Icons.account_balance_wallet_outlined,
              actionLabel: 'Add account',
              onAction: () => context.push(Routes.newAccount),
            ),
          ),
        ];
      }
      return <Widget>[
        SliverList.list(
          children: <Widget>[
            for (int index = 0; index < groups.length; index++)
              PiggyEntrance(index: index, child: groups[index]),
          ],
        ),
      ];
    }
    if (state is AccountsNotLoaded) {
      return <Widget>[
        SliverFillRemaining(
          hasScrollBody: false,
          child: PiggyErrorState(
            message: 'Accounts could not be loaded.',
            onRetry: () => _reload(context),
          ),
        ),
      ];
    }
    return <Widget>[
      SliverToBoxAdapter(
        child: PiggySkeleton(
          child: Column(
            children: <Widget>[
              AccountGroupList(
                accounts: _placeholderAccounts,
                title: 'Your Accounts',
              ),
              AccountGroupList(
                accounts: _placeholderAccounts,
                title: 'Family Accounts',
              ),
            ],
          ),
        ),
      ),
    ];
  }
}
