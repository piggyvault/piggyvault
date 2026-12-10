import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:piggy_flutter/app/routes.dart';
import 'package:piggy_flutter/blocs/accounts/accounts.dart';
import 'package:piggy_flutter/blocs/recent_transactions/bloc.dart';
import 'package:piggy_flutter/blocs/transaction_summary/transaction_summary.dart';
import 'package:piggy_flutter/design_system/components/piggy_glass_surface.dart';
import 'package:piggy_flutter/design_system/design_system.dart';
import 'package:piggy_flutter/models/models.dart';
import 'package:piggy_flutter/utils/common.dart';
import 'package:piggy_flutter/widgets/tab_page.dart';

/// A financial dashboard with balances, monthly cash flow and recent activity.
class OverviewScreen extends StatefulWidget {
  const OverviewScreen({super.key});

  @override
  State<OverviewScreen> createState() => _OverviewScreenState();
}

class _OverviewScreenState extends State<OverviewScreen> {
  static final DateFormat _monthFormatter = DateFormat('MMMM yyyy');

  /// Placeholder data rendered as skeleton bones while loading.
  static final TransactionSummary _placeholder = TransactionSummary(
    10000,
    5000,
    4000,
    2000,
    1500,
    3000,
    1000,
    500,
    '50%',
    r'$',
    10,
  );

  static void _reload(BuildContext context) =>
      context.read<TransactionSummaryBloc>().add(RefreshTransactionSummary());

  static GetTransactionsInput _recentInput() => GetTransactionsInput(
    type: 'tenant',
    accountId: null,
    startDate: DateTime.now().subtract(const Duration(days: 30)),
    endDate: DateTime.now(),
    groupBy: TransactionsGroupBy.date,
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final RecentTransactionsBloc bloc = context
          .read<RecentTransactionsBloc>();
      if (bloc.state is RecentTransactionsEmpty) {
        bloc.add(FetchRecentTransactions(input: _recentInput()));
      }
    });
  }

  static Future<void> _refresh(BuildContext context) async {
    final TransactionSummaryBloc bloc = context.read<TransactionSummaryBloc>();
    bloc.add(RefreshTransactionSummary());
    final AccountsBloc accountsBloc = context.read<AccountsBloc>();
    accountsBloc.add(LoadAccounts());
    final RecentTransactionsBloc recentBloc = context
        .read<RecentTransactionsBloc>();
    recentBloc.add(FetchRecentTransactions(input: _recentInput()));
    await Future.wait<void>(<Future<void>>[
      waitForState<TransactionSummaryState>(
        bloc.stream,
        (TransactionSummaryState state) =>
            state is TransactionSummaryLoaded ||
            state is TransactionSummaryError,
      ),
      waitForState<AccountsState>(
        accountsBloc.stream,
        (AccountsState state) =>
            state is AccountsLoaded || state is AccountsNotLoaded,
      ),
      waitForState<RecentTransactionsState>(
        recentBloc.stream,
        (RecentTransactionsState state) =>
            state is RecentTransactionsLoaded ||
            state is RecentTransactionsEmpty ||
            state is RecentTransactionsError,
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<TransactionSummaryBloc, TransactionSummaryState>(
      builder: (BuildContext context, TransactionSummaryState state) {
        return PiggyScaffold(
          title: 'Overview',
          onRefresh: () => _refresh(context),
          slivers: <Widget>[..._body(context, state), const TabBottomSpacer()],
        );
      },
    );
  }

  List<Widget> _body(BuildContext context, TransactionSummaryState state) {
    final String month = _monthFormatter.format(DateTime.now());
    if (state is TransactionSummaryLoaded) {
      final List<Widget> sections = <Widget>[
        OverviewBalanceSection(summary: state.summary),
        OverviewMonthSection(summary: state.summary, month: month),
        const OverviewAccountsSection(),
        const OverviewActivitySection(),
      ];
      return <Widget>[
        SliverList.list(
          children: <Widget>[
            for (int index = 0; index < sections.length; index++)
              PiggyEntrance(index: index, child: sections[index]),
          ],
        ),
      ];
    }
    if (state is TransactionSummaryError) {
      return <Widget>[
        SliverFillRemaining(
          hasScrollBody: false,
          child: PiggyErrorState(
            message: 'Your summary could not be loaded.',
            onRetry: () => _reload(context),
          ),
        ),
      ];
    }
    // TransactionSummaryEmpty (not requested yet) and TransactionSummaryLoading.
    return <Widget>[
      SliverToBoxAdapter(
        child: PiggySkeleton(
          child: Column(
            children: <Widget>[
              OverviewBalanceSection(summary: _placeholder),
              OverviewMonthSection(summary: _placeholder, month: month),
            ],
          ),
        ),
      ),
    ];
  }
}

/// A compact side-by-side view of monthly income, spending and savings.
class OverviewMonthSection extends StatelessWidget {
  const OverviewMonthSection({
    super.key,
    required this.summary,
    required this.month,
  });

  final TransactionSummary summary;
  final String month;

  @override
  Widget build(BuildContext context) {
    final PiggyTokens tokens = PiggyTokens.of(context);
    final String symbol = summary.currencySymbol ?? '';
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: tokens.spacing.l,
        vertical: tokens.spacing.s,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: EdgeInsets.fromLTRB(
              tokens.spacing.l,
              0,
              tokens.spacing.l,
              tokens.spacing.s,
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      'Monthly snapshot',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                Text(
                  month,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: _MonthlySummaryCard(
                  title: 'You',
                  income: '${summary.userIncome.toMoney()} $symbol',
                  expense: '${summary.userExpense.toMoney()} $symbol',
                  saved: '${summary.userSaved.toMoney()} $symbol',
                  savedType: PiggyAmountText.typeForValue(
                    summary.userSaved ?? 0,
                  ),
                ),
              ),
              SizedBox(width: tokens.spacing.s),
              Expanded(
                child: _MonthlySummaryCard(
                  title: 'Household',
                  income: '${summary.tenantIncome.toMoney()} $symbol',
                  expense: '${summary.tenantExpense.toMoney()} $symbol',
                  saved: '${summary.tenantSaved.toMoney()} $symbol',
                  savedType: PiggyAmountText.typeForValue(
                    summary.tenantSaved ?? 0,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MonthlySummaryCard extends StatelessWidget {
  const _MonthlySummaryCard({
    required this.title,
    required this.income,
    required this.expense,
    required this.saved,
    required this.savedType,
  });

  final String title;
  final String income;
  final String expense;
  final String saved;
  final PiggyAmountType savedType;

  @override
  Widget build(BuildContext context) {
    final PiggyTokens tokens = PiggyTokens.of(context);
    final ThemeData theme = Theme.of(context);
    return PiggyCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(title, style: theme.textTheme.titleSmall),
          SizedBox(height: tokens.spacing.m),
          _MonthlyMetric(
            label: 'Income',
            amount: income,
            type: PiggyAmountType.income,
          ),
          SizedBox(height: tokens.spacing.s),
          _MonthlyMetric(
            label: 'Spent',
            amount: expense,
            type: PiggyAmountType.expense,
          ),
          SizedBox(height: tokens.spacing.s),
          _MonthlyMetric(label: 'Saved', amount: saved, type: savedType),
        ],
      ),
    );
  }
}

class _MonthlyMetric extends StatelessWidget {
  const _MonthlyMetric({
    required this.label,
    required this.amount,
    required this.type,
  });

  final String label;
  final String amount;
  final PiggyAmountType type;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        PiggyAmountText(amount, type: type, style: theme.textTheme.titleSmall),
      ],
    );
  }
}

/// A prominent balance card with a restrained liquid-glass contribution chip.
class OverviewBalanceSection extends StatelessWidget {
  const OverviewBalanceSection({super.key, required this.summary});

  final TransactionSummary summary;

  @override
  Widget build(BuildContext context) {
    final PiggyTokens tokens = PiggyTokens.of(context);
    final ThemeData theme = Theme.of(context);
    final String symbol = summary.currencySymbol ?? '';
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: tokens.spacing.l,
        vertical: tokens.spacing.s,
      ),
      child: PiggyCard(
        padding: EdgeInsets.all(tokens.spacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.account_balance_wallet_outlined,
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
                ),
                SizedBox(width: tokens.spacing.m),
                Expanded(
                  child: Text(
                    'Your money, at a glance',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: tokens.spacing.xl),
            Text(
              'Household balance',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            PiggyAmountText(
              '${summary.tenantNetWorth.toMoney()} $symbol',
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(height: tokens.spacing.m),
            PiggyGlassSurface(
              borderRadius: tokens.radii.pillBorderRadius,
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: tokens.spacing.m,
                  vertical: tokens.spacing.s,
                ),
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: tokens.spacing.s,
                  children: <Widget>[
                    Icon(
                      Icons.group_outlined,
                      size: 18,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    Text(
                      'Your share',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      summary.networthPercentage ?? '—',
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(vertical: tokens.spacing.m),
              child: Divider(
                height: 1,
                color: theme.colorScheme.outlineVariant,
              ),
            ),
            Row(
              children: <Widget>[
                Expanded(
                  child: _BalanceStat(
                    label: 'Your balance',
                    value: '${summary.userNetWorth.toMoney()} $symbol',
                  ),
                ),
                SizedBox(width: tokens.spacing.m),
                Expanded(
                  child: _BalanceStat(
                    label: 'Transactions',
                    value: '${summary.totalFamilyTransactionsCount ?? 0}',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _BalanceStat extends StatelessWidget {
  const _BalanceStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        PiggyAmountText(value, style: theme.textTheme.titleSmall),
      ],
    );
  }
}

class OverviewAccountsSection extends StatelessWidget {
  const OverviewAccountsSection({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AccountsBloc, AccountsState>(
      builder: (BuildContext context, AccountsState state) {
        if (state is AccountsLoading) {
          return const PiggySkeleton(
            child: PiggySection(
              header: 'Accounts',
              children: <Widget>[
                PiggyListTile(title: Text('Loading accounts')),
              ],
            ),
          );
        }
        if (state is! AccountsLoaded) {
          return const PiggySection(
            header: 'Accounts',
            children: <Widget>[
              PiggyListTile(
                leading: Icon(Icons.account_balance_outlined),
                title: Text('Accounts unavailable'),
                subtitle: Text('Pull to refresh and try again.'),
              ),
            ],
          );
        }

        final List<Account> accounts = <Account>[
          ...?state.userAccounts,
          ...?state.familyAccounts,
        ].where((Account account) => !account.isArchived).take(3).toList();
        return PiggySection(
          header: 'Accounts',
          children: <Widget>[
            if (accounts.isEmpty)
              PiggyListTile(
                leading: const Icon(Icons.add_circle_outline),
                title: const Text('Add your first account'),
                subtitle: const Text('Bring your balances together.'),
                onTap: () => context.push(Routes.newAccount),
              )
            else
              for (final Account account in accounts)
                _AccountPreviewTile(account: account),
            PiggyListTile(
              leading: const Icon(Icons.arrow_forward_rounded),
              title: const Text('View all accounts'),
              onTap: () => context.go(Routes.accounts),
            ),
          ],
        );
      },
    );
  }
}

class _AccountPreviewTile extends StatelessWidget {
  const _AccountPreviewTile({required this.account});

  final Account account;

  @override
  Widget build(BuildContext context) {
    final String? accountId = account.id;
    final String currency = account.currencySymbol ?? '';
    final String currencyCode = account.currencyCode ?? '';
    return PiggyListTile(
      leading: const Icon(Icons.account_balance_outlined),
      title: Text(account.name ?? 'Account'),
      subtitle: Text('${account.accountType ?? 'Account'} · $currencyCode'),
      trailing: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.36,
        ),
        child: PiggyAmountText(
          '${account.currentBalance.toMoney()} $currency',
          alignment: AlignmentDirectional.centerEnd,
        ),
      ),
      onTap: accountId == null
          ? null
          : () => context.push(Routes.accountDetail(accountId)),
    );
  }
}

class OverviewActivitySection extends StatelessWidget {
  const OverviewActivitySection({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<RecentTransactionsBloc, RecentTransactionsState>(
      builder: (BuildContext context, RecentTransactionsState state) {
        if (state is RecentTransactionsLoading ||
            state is RecentTransactionsEmpty && state.filters == null) {
          return const PiggySkeleton(
            child: PiggySection(
              header: 'Recent activity',
              children: <Widget>[
                PiggyListTile(title: Text('Loading recent activity')),
              ],
            ),
          );
        }
        if (state is RecentTransactionsLoaded) {
          final List<Transaction> transactions = state
              .allTransactions
              .transactions
              .take(3)
              .toList();
          return PiggySection(
            header: 'Recent activity',
            children: <Widget>[
              if (transactions.isEmpty)
                const PiggyListTile(
                  leading: Icon(Icons.receipt_long_outlined),
                  title: Text('No recent transactions'),
                  subtitle: Text('Your latest activity will appear here.'),
                )
              else
                for (final Transaction transaction in transactions)
                  _TransactionPreviewTile(transaction: transaction),
              PiggyListTile(
                leading: const Icon(Icons.arrow_forward_rounded),
                title: const Text('View all transactions'),
                onTap: () => context.go(Routes.transactions),
              ),
            ],
          );
        }
        if (state is RecentTransactionsError) {
          return const PiggySection(
            header: 'Recent activity',
            children: <Widget>[
              PiggyListTile(
                leading: Icon(Icons.sync_problem_outlined),
                title: Text('Activity unavailable'),
                subtitle: Text('Pull to refresh and try again.'),
              ),
            ],
          );
        }
        return const PiggySection(
          header: 'Recent activity',
          children: <Widget>[
            PiggyListTile(
              leading: Icon(Icons.receipt_long_outlined),
              title: Text('No recent transactions'),
              subtitle: Text('Your latest activity will appear here.'),
            ),
          ],
        );
      },
    );
  }
}

class _TransactionPreviewTile extends StatelessWidget {
  const _TransactionPreviewTile({required this.transaction});

  final Transaction transaction;

  String _subtitle() {
    final List<String> details = <String?>[
      transaction.categoryName,
      transaction.accountName,
      if (transaction.transactionTime case final String time)
        tryFormatDate(time),
    ].whereType<String>().where((String value) => value.isNotEmpty).toList();
    return details.join(' · ');
  }

  static String? tryFormatDate(String value) {
    try {
      return DateFormat('d MMM').format(DateTime.parse(value));
    } on FormatException {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final String? transactionId = transaction.id;
    final String symbol = transaction.accountCurrencySymbol ?? '';
    final double amount = transaction.amount ?? 0;
    return PiggyListTile(
      leading: Icon(getIconOrDefault(transaction.categoryIcon)),
      title: Text(
        transaction.description?.isNotEmpty == true
            ? transaction.description!
            : 'Transaction',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(_subtitle(), maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.32,
        ),
        child: PiggyAmountText(
          '${amount.toMoney()} $symbol',
          type: PiggyAmountText.typeForValue(amount),
          alignment: AlignmentDirectional.centerEnd,
        ),
      ),
      onTap: transactionId == null
          ? null
          : () => context.push(Routes.transactionDetail(transactionId)),
    );
  }
}
