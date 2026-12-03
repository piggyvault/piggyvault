import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:piggy_flutter/blocs/account/bloc.dart';
import 'package:piggy_flutter/blocs/account_transactions/bloc.dart';
import 'package:piggy_flutter/blocs/transaction/transaction.dart';
import 'package:piggy_flutter/blocs/transaction_detail/bloc.dart';
import 'package:piggy_flutter/design_system/design_system.dart';
import 'package:piggy_flutter/features/ledger/ledger_screen.dart';
import 'package:piggy_flutter/models/models.dart';
import 'package:piggy_flutter/repositories/repositories.dart';
import 'package:piggy_flutter/utils/common.dart';
import 'package:piggy_flutter/widgets/add_transaction_fab.dart';
import 'package:piggy_flutter/widgets/tab_page.dart';

import 'account_form.dart';

/// An account's ledger: its current balance and type above the account's
/// transactions.
class AccountDetailPage extends StatefulWidget {
  const AccountDetailPage({
    super.key,
    required this.account,
    required this.transactionRepository,
    required this.accountRepository,
    this.animationController,
  });

  final Account account;
  final TransactionRepository transactionRepository;
  final AccountRepository accountRepository;

  /// Unused; kept so existing callers still compile.
  final AnimationController? animationController;

  @override
  State<AccountDetailPage> createState() => _AccountDetailPageState();
}

class _AccountDetailPageState extends State<AccountDetailPage> {
  late final AccountBloc _accountBloc = AccountBloc(
    accountRepository: widget.accountRepository,
    transactionDetailBloc: BlocProvider.of<TransactionDetailBloc>(context),
    transactionsBloc: BlocProvider.of<TransactionBloc>(context),
  );

  late final AccountLedgerSource _source = AccountLedgerSource(
    accountId: widget.account.id,
    bloc: AccountTransactionsBloc(
      transactionRepository: widget.transactionRepository,
      transactionBloc: BlocProvider.of<TransactionBloc>(context),
    ),
  );

  @override
  void initState() {
    super.initState();
    _accountBloc.add(FetchAccount(accountId: widget.account.id!));
  }

  @override
  void dispose() {
    unawaited(_accountBloc.close());
    super.dispose();
  }

  Future<void> _refreshAccount() {
    final Future<void> settled = waitForState<AccountState>(
      _accountBloc.stream,
      (AccountState state) => state is! AccountLoading,
    );
    _accountBloc.add(FetchAccount(accountId: widget.account.id!));
    return settled;
  }

  void _edit() {
    unawaited(
      Navigator.push(
        context,
        MaterialPageRoute<DismissDialogAction>(
          builder: (BuildContext context) =>
              AccountFormScreen(account: widget.account, title: 'Edit Account'),
          fullscreenDialog: true,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LedgerScreen(
      title: widget.account.name ?? 'Account',
      source: _source,
      onEdit: _edit,
      editTooltip: 'Edit account',
      onRefresh: _refreshAccount,
      primaryAction: widget.account.isArchived
          ? null
          : AddTransactionFab(account: widget.account),
      header: BlocBuilder<AccountBloc, AccountState>(
        bloc: _accountBloc,
        builder: (BuildContext context, AccountState state) =>
            AccountLedgerHeader(
              account: state is AccountLoaded ? state.account : widget.account,
              loading: state is AccountLoading || state is AccountEmpty,
            ),
      ),
    );
  }
}

/// The balance / type header of an account ledger.
class AccountLedgerHeader extends StatelessWidget {
  const AccountLedgerHeader({
    super.key,
    required this.account,
    this.loading = false,
  });

  final Account account;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final PiggyTokens tokens = PiggyTokens.of(context);
    final ThemeData theme = Theme.of(context);
    final double balance = account.currentBalance ?? 0;
    final TextStyle? captionStyle = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final Widget amount = PiggyAmountText(
      '${balance.toMoney()} ${account.currencySymbol ?? ''}',
      type: PiggyAmountText.typeForValue(balance),
      style: theme.textTheme.headlineMedium?.copyWith(
        fontWeight: FontWeight.w700,
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text('Current balance', style: captionStyle),
        SizedBox(height: tokens.spacing.xs),
        if (loading) PiggySkeleton(child: amount) else amount,
        SizedBox(height: tokens.spacing.xs),
        Text(
          <String>[
            if (account.accountType != null) account.accountType!,
            if (account.currencyCode != null) account.currencyCode!,
            if (account.isArchived) 'Archived',
          ].join(' · '),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: captionStyle,
        ),
      ],
    );
  }
}
