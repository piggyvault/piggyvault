import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:piggy_flutter/app/routes.dart';
import 'package:piggy_flutter/blocs/auth/auth.dart';
import 'package:piggy_flutter/blocs/recent_transactions/bloc.dart';
import 'package:piggy_flutter/blocs/transaction/transaction.dart';
import 'package:piggy_flutter/blocs/transaction_detail/bloc.dart';
import 'package:piggy_flutter/design_system/design_system.dart';
import 'package:piggy_flutter/models/models.dart';
import 'package:piggy_flutter/screens/transaction/transaction_form.dart';
import 'package:piggy_flutter/utils/common.dart';
import 'package:piggy_flutter/widgets/tab_page.dart';
import 'package:piggy_flutter/widgets/transaction_sections.dart';

/// The Transactions tab: recent tenant transactions grouped by date, with
/// search, a date range, pull-to-refresh and swipe edit / delete.
class RecentTransactionsPage extends StatefulWidget {
  const RecentTransactionsPage({super.key});

  @override
  State<RecentTransactionsPage> createState() => RecentTransactionsPageState();
}

class RecentTransactionsPageState extends State<RecentTransactionsPage> {
  final TextEditingController _searchController = TextEditingController();

  DateTime _startDate = DateTime.now().add(const Duration(days: -30));
  DateTime _endDate = DateTime.now();

  /// Id of a delete started from this page, so only its outcome is announced.
  String? _pendingDeleteId;

  static final DateFormat _rangeFormatter = DateFormat('d MMM');

  RecentTransactionsBloc get _bloc => context.read<RecentTransactionsBloc>();

  GetTransactionsInput _input() => GetTransactionsInput(
    type: 'tenant',
    accountId: null,
    startDate: _startDate,
    endDate: _endDate,
    groupBy: TransactionsGroupBy.date,
  );

  /// Repeats the last request (or the page's date range when none was made).
  void _reload() => _bloc.add(
    FetchRecentTransactions(input: _bloc.state.filters ?? _input()),
  );

  Future<void> _refresh() {
    final RecentTransactionsBloc bloc = _bloc;
    _reload();
    return waitForState<RecentTransactionsState>(
      bloc.stream,
      (RecentTransactionsState state) => state is! RecentTransactionsLoading,
    );
  }

  void _onSearchChanged(String query) =>
      _bloc.add(FilterRecentTransactions(query));

  void _clearSearch() {
    _searchController.clear();
    _onSearchChanged('');
  }

  bool _canModify(Transaction transaction) {
    final AuthState auth = context.read<AuthBloc>().state;
    // Same rule as the detail screen: only the creator may edit or delete.
    return auth is AuthAuthenticated &&
        transaction.creatorUserName == auth.user?.userName;
  }

  void _edit(Transaction transaction) {
    final TransactionBloc transactionBloc = context.read<TransactionBloc>();
    unawaited(
      Navigator.of(context, rootNavigator: true).push<DismissDialogAction>(
        transactionFormRoute<DismissDialogAction>(
          builder: (BuildContext context) => TransactionFormPage(
            transactionsBloc: transactionBloc,
            transaction: transaction,
            title: 'Edit Transaction',
          ),
        ),
      ),
    );
  }

  Future<void> _delete(Transaction transaction) async {
    final TransactionDetailBloc detailBloc = context
        .read<TransactionDetailBloc>();
    final bool confirmed = await PiggyConfirmDialog.show(
      context,
      title: 'Delete transaction?',
      message:
          'Are you sure you want to delete "${transaction.description}" of '
          '${transaction.amount.toMoney()} '
          '${transaction.accountCurrencySymbol ?? ''}?',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!confirmed || !mounted) {
      return;
    }
    unawaited(HapticFeedback.mediumImpact());
    setState(() => _pendingDeleteId = transaction.id);
    detailBloc.add(DeleteTransaction(transactionId: transaction.id!));
  }

  void _onDeleteState(BuildContext context, TransactionDetailState state) {
    if (state is TransactionDeleted) {
      setState(() => _pendingDeleteId = null);
      PiggyToast.show(
        context,
        message: 'Transaction deleted',
        type: PiggyToastType.success,
      );
    } else if (state is TransactionDetailError) {
      setState(() => _pendingDeleteId = null);
      PiggyToast.show(
        context,
        message: 'The transaction could not be deleted',
        type: PiggyToastType.error,
      );
    }
  }

  void _onRecentState(BuildContext context, RecentTransactionsState state) {
    // A reload drops the bloc's filter; re-apply the query still in the field.
    if (state is RecentTransactionsLoaded &&
        identical(state.filteredTransactions, state.allTransactions) &&
        _searchController.text.isNotEmpty) {
      _onSearchChanged(_searchController.text);
    }
  }

  Future<void> _pickDates() async {
    final GetTransactionsInput? filters = _bloc.state.filters;
    final DateTime start = filters?.startDate ?? _startDate;
    final DateTime end = filters?.endDate ?? _endDate;
    final DateTimeRange? range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      initialDateRange: DateTimeRange(
        start: start,
        end: end.isBefore(start) ? start : end,
      ),
    );
    if (range == null || !mounted) {
      return;
    }
    setState(() {
      _startDate = range.start;
      _endDate = range.end;
    });
    _bloc.add(FetchRecentTransactions(input: _input()));
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<TransactionDetailBloc, TransactionDetailState>(
          listenWhen: (_, _) => _pendingDeleteId != null,
          listener: _onDeleteState,
        ),
        BlocListener<RecentTransactionsBloc, RecentTransactionsState>(
          listener: _onRecentState,
        ),
      ],
      child: BlocBuilder<RecentTransactionsBloc, RecentTransactionsState>(
        builder: (BuildContext context, RecentTransactionsState state) {
          return PiggyScaffold(
            title: 'Transactions',
            onRefresh: _refresh,
            actions: <Widget>[
              PiggyIconButton(
                icon: const Icon(Icons.date_range),
                tooltip: 'Choose dates',
                onPressed: () => unawaited(_pickDates()),
              ),
            ],
            searchBar: PiggySearchBar(
              controller: _searchController,
              placeholder: 'Search transactions',
              onChanged: _onSearchChanged,
              onCancel: _clearSearch,
            ),
            slivers: <Widget>[
              ..._body(context, state),
              const TabBottomSpacer(),
            ],
          );
        },
      ),
    );
  }

  List<Widget> _body(BuildContext context, RecentTransactionsState state) {
    if (state is RecentTransactionsLoaded) {
      final TransactionsResult result = state.filteredTransactions;
      if (result.transactions.isEmpty) {
        return <Widget>[
          SliverFillRemaining(
            hasScrollBody: false,
            child: PiggyEmptyState(
              title: 'No matching transactions',
              message: 'Nothing matches "${_searchController.text}".',
              icon: Icons.search_off,
              actionLabel: 'Clear search',
              onAction: _clearSearch,
            ),
          ),
        ];
      }
      return <Widget>[
        SliverToBoxAdapter(child: _summaryLine(context, state)),
        TransactionSectionsSliver(
          items: result.sections,
          canModify: _canModify,
          onEdit: _edit,
          onDelete: _delete,
        ),
      ];
    }
    if (state is RecentTransactionsError) {
      return <Widget>[
        SliverFillRemaining(
          hasScrollBody: false,
          child: PiggyErrorState(
            message: 'Transactions could not be loaded.',
            onRetry: _reload,
          ),
        ),
      ];
    }
    // The initial empty state has no filters: nothing was requested yet.
    if (state is RecentTransactionsEmpty && state.filters != null) {
      return <Widget>[
        SliverFillRemaining(
          hasScrollBody: false,
          child: PiggyEmptyState(
            title: 'No transactions',
            message: 'Nothing was recorded in this period.',
            icon: Icons.receipt_long,
            actionLabel: 'Add transaction',
            onAction: () => context.push(Routes.newTransaction),
          ),
        ),
      ];
    }
    return <Widget>[
      SliverToBoxAdapter(
        child: PiggySkeleton(
          child: Column(
            children: <Widget>[
              for (final TransactionGroupItem item in _placeholderGroups)
                TransactionSection(item: item),
            ],
          ),
        ),
      ),
    ];
  }

  Widget _summaryLine(BuildContext context, RecentTransactionsLoaded state) {
    final PiggyTokens tokens = PiggyTokens.of(context);
    final ThemeData theme = Theme.of(context);
    final GetTransactionsInput? filters = state.filters;
    final int count = state.filteredTransactions.transactions.length;
    final String range = filters?.startDate == null || filters?.endDate == null
        ? ''
        : ' · ${_rangeFormatter.format(filters!.startDate!)} – '
              '${_rangeFormatter.format(filters.endDate!)}';
    return Padding(
      padding: EdgeInsets.fromLTRB(
        tokens.spacing.xxl,
        tokens.spacing.xs,
        tokens.spacing.xxl,
        tokens.spacing.xs,
      ),
      child: Text(
        '$count ${count == 1 ? 'transaction' : 'transactions'}$range',
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }

  static final List<TransactionGroupItem> _placeholderGroups =
      <TransactionGroupItem>[
        for (int group = 0; group < 2; group++)
          TransactionGroupItem(
              title: 'Mon, Jan 1, 26',
              groupby: TransactionsGroupBy.date,
            )
            ..transactions.addAll(<Transaction>[
              for (int row = 0; row < 3; row++)
                Transaction(
                  amount: -100,
                  balance: 1000,
                  categoryName: 'Category name',
                  description: 'Transaction description',
                  creatorUserName: 'Member',
                  accountName: 'Account',
                  accountCurrencySymbol: r'$',
                ),
            ]),
      ];
}
