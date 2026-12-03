import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:piggy_flutter/blocs/account_transactions/bloc.dart';
import 'package:piggy_flutter/blocs/category_transactions/bloc.dart';
import 'package:piggy_flutter/blocs/transaction_detail/bloc.dart';
import 'package:piggy_flutter/design_system/design_system.dart';
import 'package:piggy_flutter/models/models.dart';
import 'package:piggy_flutter/widgets/adaptive_primary_action.dart';
import 'package:piggy_flutter/widgets/tab_page.dart';
import 'package:piggy_flutter/widgets/transaction_sections.dart';

/// What a [LedgerScreen] shows for its transactions.
sealed class LedgerState {
  const LedgerState();
}

/// Transactions are being fetched (or nothing was requested yet).
final class LedgerLoading extends LedgerState {
  const LedgerLoading();
}

/// The requested period has no transactions.
final class LedgerEmpty extends LedgerState {
  const LedgerEmpty();
}

/// Transactions were loaded; [result] is the currently filtered result.
final class LedgerLoaded extends LedgerState {
  const LedgerLoaded(this.result, {required this.isFiltered});

  final TransactionsResult result;

  /// False when [result] is the unfiltered fetch result (a search query has
  /// not been applied to it yet).
  final bool isFiltered;
}

/// Fetching the transactions failed.
final class LedgerError extends LedgerState {
  const LedgerError();
}

/// The data behind a [LedgerScreen]: fetches a date range of transactions and
/// filters them by a search query.
abstract interface class LedgerDataSource {
  LedgerState get state;

  Stream<LedgerState> get stream;

  /// Fetches the transactions of [range].
  void fetch(DateTimeRange range);

  /// Filters the loaded transactions by description.
  void filter(String query);

  Future<void> close();
}

/// Ledger data of one account, backed by [AccountTransactionsBloc].
class AccountLedgerSource implements LedgerDataSource {
  AccountLedgerSource({required this.accountId, required this.bloc});

  final String? accountId;
  final AccountTransactionsBloc bloc;

  @override
  LedgerState get state => _map(bloc.state);

  @override
  Stream<LedgerState> get stream => bloc.stream.map(_map);

  @override
  void fetch(DateTimeRange range) => bloc.add(
    FetchAccountTransactions(
      input: GetTransactionsInput(
        type: 'account',
        accountId: accountId,
        startDate: range.start,
        endDate: range.end,
        groupBy: TransactionsGroupBy.date,
      ),
    ),
  );

  @override
  void filter(String query) => bloc.add(FilterAccountTransactions(query));

  @override
  Future<void> close() => bloc.close();

  static LedgerState _map(AccountTransactionsState state) {
    if (state is AccountTransactionsLoaded) {
      return LedgerLoaded(
        state.filteredAccountTransactions,
        isFiltered: !identical(
          state.filteredAccountTransactions,
          state.allAccountTransactions,
        ),
      );
    }
    if (state is AccountTransactionsError) {
      return const LedgerError();
    }
    // The initial empty state has no filters: nothing was requested yet.
    if (state is AccountTransactionsEmpty && state.filters != null) {
      return const LedgerEmpty();
    }
    return const LedgerLoading();
  }
}

/// Ledger data of one category, backed by [CategoryTransactionsBloc].
class CategoryLedgerSource implements LedgerDataSource {
  CategoryLedgerSource({required this.categoryId, required this.bloc});

  final String? categoryId;
  final CategoryTransactionsBloc bloc;

  @override
  LedgerState get state => _map(bloc.state);

  @override
  Stream<LedgerState> get stream => bloc.stream.map(_map);

  @override
  void fetch(DateTimeRange range) => bloc.add(
    FetchCategoryTransactions(
      input: GetTransactionsInput(
        type: 'category',
        categoryId: categoryId,
        startDate: range.start,
        endDate: range.end,
        groupBy: TransactionsGroupBy.date,
      ),
    ),
  );

  @override
  void filter(String query) => bloc.add(FilterCategoryTransactions(query));

  @override
  Future<void> close() => bloc.close();

  static LedgerState _map(CategoryTransactionsState state) {
    if (state is CategoryTransactionsLoaded) {
      return LedgerLoaded(
        state.filterdCategoryTransactions,
        isFiltered: !identical(
          state.filterdCategoryTransactions,
          state.allCategoryTransactions,
        ),
      );
    }
    if (state is CategoryTransactionsError) {
      return const LedgerError();
    }
    if (state is CategoryTransactionsEmpty && state.filters != null) {
      return const LedgerEmpty();
    }
    return const LedgerLoading();
  }
}

/// Shared transaction ledger for an account or a category: a [header] card,
/// a date range chosen in a sheet, search, transactions grouped by date,
/// pull-to-refresh and an optional edit action.
///
/// The screen takes ownership of [source] and closes it when disposed.
class LedgerScreen extends StatefulWidget {
  const LedgerScreen({
    super.key,
    required this.title,
    required this.header,
    required this.source,
    this.onEdit,
    this.editTooltip = 'Edit',
    this.primaryAction,
    this.onRefresh,
    this.initialRange,
  });

  final String title;

  /// Content of the card above the transactions (balance, icon, ...).
  final Widget header;
  final LedgerDataSource source;

  /// Opens the owning account / category form; hides the action when null.
  final VoidCallback? onEdit;
  final String editTooltip;

  /// Shown as the floating action button or on the side strip.
  final Widget? primaryAction;

  /// Refreshes header data alongside the transactions.
  final Future<void> Function()? onRefresh;

  /// Defaults to the last 30 days.
  final DateTimeRange? initialRange;

  /// The range used when none is given: the last 30 days.
  static DateTimeRange defaultRange([DateTime? now]) {
    final DateTime end = now ?? DateTime.now();
    return DateTimeRange(start: end.add(const Duration(days: -30)), end: end);
  }

  @override
  State<LedgerScreen> createState() => _LedgerScreenState();
}

class _LedgerScreenState extends State<LedgerScreen> {
  final TextEditingController _searchController = TextEditingController();
  late DateTimeRange _range =
      widget.initialRange ?? LedgerScreen.defaultRange();
  late LedgerState _state = widget.source.state;
  late final StreamSubscription<LedgerState> _subscription;

  static final DateFormat _rangeFormatter = DateFormat('d MMM yyyy');

  @override
  void initState() {
    super.initState();
    _subscription = widget.source.stream.listen(_onState);
    widget.source.fetch(_range);
  }

  void _onState(LedgerState state) {
    // A reload drops the source's filter; re-apply the query in the field.
    if (state is LedgerLoaded &&
        !state.isFiltered &&
        _searchController.text.isNotEmpty) {
      widget.source.filter(_searchController.text);
    }
    if (mounted) {
      setState(() => _state = state);
    }
  }

  @override
  void dispose() {
    unawaited(_subscription.cancel());
    unawaited(widget.source.close());
    _searchController.dispose();
    super.dispose();
  }

  void _reload() => widget.source.fetch(_range);

  Future<void> _refresh() {
    final Future<void> settled = waitForState<LedgerState>(
      widget.source.stream,
      (LedgerState state) => state is! LedgerLoading,
    );
    _reload();
    return Future.wait<void>(<Future<void>>[
      settled,
      if (widget.onRefresh != null) widget.onRefresh!(),
    ]);
  }

  void _clearSearch() {
    _searchController.clear();
    widget.source.filter('');
  }

  Future<void> _pickRange() async {
    final DateTimeRange? range = await PiggySheet.show<DateTimeRange>(
      context: context,
      title: 'Date range',
      builder: (BuildContext context) => LedgerDateRangeSheet(selected: _range),
    );
    if (range == null || !mounted) {
      return;
    }
    setState(() => _range = range);
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<TransactionDetailBloc, TransactionDetailState>(
      // A transaction deleted from the detail screen leaves this list.
      listener: (BuildContext context, TransactionDetailState state) {
        if (state is TransactionDeleted) {
          _reload();
        }
      },
      child: AdaptivePrimaryAction(
        action: widget.primaryAction,
        builder: (BuildContext context, Widget? fab) => PiggyScaffold(
          title: widget.title,
          onRefresh: _refresh,
          floatingActionButton: fab,
          actions: <Widget>[
            if (widget.onEdit != null)
              PiggyIconButton(
                icon: const Icon(Icons.edit),
                tooltip: widget.editTooltip,
                onPressed: widget.onEdit,
              ),
          ],
          slivers: <Widget>[
            SliverToBoxAdapter(child: _headerCard(context)),
            SliverPadding(
              padding: EdgeInsets.symmetric(
                horizontal: PiggyTokens.of(context).spacing.l,
                vertical: PiggyTokens.of(context).spacing.s,
              ),
              sliver: SliverToBoxAdapter(
                child: PiggySearchBar(
                  controller: _searchController,
                  placeholder: 'Search transactions',
                  onChanged: widget.source.filter,
                  onCancel: _clearSearch,
                ),
              ),
            ),
            ..._body(context),
          ],
        ),
      ),
    );
  }

  Widget _headerCard(BuildContext context) {
    final PiggyTokens tokens = PiggyTokens.of(context);
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        tokens.spacing.l,
        tokens.spacing.s,
        tokens.spacing.l,
        tokens.spacing.s,
      ),
      child: PiggyCard(
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: EdgeInsets.all(tokens.spacing.l),
              child: widget.header,
            ),
            const Divider(height: 1),
            PiggyListTile(
              key: const Key('ledger-date-range'),
              leading: Icon(Icons.date_range, color: theme.colorScheme.primary),
              title: const Text('Date range'),
              subtitle: Text(
                '${_rangeFormatter.format(_range.start)} – '
                '${_rangeFormatter.format(_range.end)}',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: _pickRange,
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _body(BuildContext context) {
    final LedgerState state = _state;
    switch (state) {
      case LedgerLoaded(:final TransactionsResult result):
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
          SliverToBoxAdapter(child: _summaryLine(context, result)),
          TransactionSectionsSliver(items: result.sections),
        ];
      case LedgerError():
        return <Widget>[
          SliverFillRemaining(
            hasScrollBody: false,
            child: PiggyErrorState(
              message: 'Transactions could not be loaded.',
              onRetry: _reload,
            ),
          ),
        ];
      case LedgerEmpty():
        return const <Widget>[
          SliverFillRemaining(
            hasScrollBody: false,
            child: PiggyEmptyState(
              title: 'No transactions',
              message: 'Nothing was recorded in this period.',
              icon: Icons.receipt_long,
            ),
          ),
        ];
      case LedgerLoading():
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
  }

  Widget _summaryLine(BuildContext context, TransactionsResult result) {
    final PiggyTokens tokens = PiggyTokens.of(context);
    final ThemeData theme = Theme.of(context);
    final int count = result.transactions.length;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        tokens.spacing.xxl,
        tokens.spacing.xs,
        tokens.spacing.xxl,
        tokens.spacing.xs,
      ),
      child: Text(
        '$count ${count == 1 ? 'transaction' : 'transactions'} · '
        'In ${result.totalIncome} · Out ${result.totalExpense}',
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

/// Date range presets plus a custom range picker; pops with the chosen
/// [DateTimeRange].
class LedgerDateRangeSheet extends StatelessWidget {
  const LedgerDateRangeSheet({super.key, required this.selected, this.now});

  final DateTimeRange selected;

  /// Overrides the current time (for tests).
  final DateTime? now;

  /// Named preset ranges relative to [now].
  static List<(String, DateTimeRange)> presets(DateTime now) {
    final DateTime monthStart = DateTime(now.year, now.month);
    final DateTime previousMonthStart = DateTime(now.year, now.month - 1);
    return <(String, DateTimeRange)>[
      (
        'Last 7 days',
        DateTimeRange(start: now.add(const Duration(days: -7)), end: now),
      ),
      ('Last 30 days', LedgerScreen.defaultRange(now)),
      (
        'Last 90 days',
        DateTimeRange(start: now.add(const Duration(days: -90)), end: now),
      ),
      ('This month', DateTimeRange(start: monthStart, end: now)),
      (
        'Last month',
        DateTimeRange(
          start: previousMonthStart,
          end: monthStart.subtract(const Duration(seconds: 1)),
        ),
      ),
    ];
  }

  Future<void> _pickCustom(BuildContext context) async {
    final NavigatorState navigator = Navigator.of(context);
    final DateTime today = now ?? DateTime.now();
    final DateTimeRange? range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(today.year + 1, 12, 31),
      initialDateRange: selected,
    );
    if (range != null) {
      navigator.pop(range);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (final (String label, DateTimeRange range) in presets(
          now ?? DateTime.now(),
        ))
          PiggyListTile(
            title: Text(label),
            onTap: () => Navigator.of(context).pop(range),
          ),
        PiggyListTile(
          leading: const Icon(Icons.edit_calendar),
          title: const Text('Custom range…'),
          onTap: () => _pickCustom(context),
        ),
      ],
    );
  }
}
