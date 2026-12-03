import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:piggy_flutter/blocs/categorywise_accounts_report/bloc.dart';
import 'package:piggy_flutter/design_system/design_system.dart';
import 'package:piggy_flutter/models/models.dart';
import 'package:piggy_flutter/repositories/repositories.dart';
import 'package:piggy_flutter/widgets/tab_page.dart';

import 'categorywise_accounts_list.dart';

/// Expenses of the selected period grouped by category and account.
class CategorywiseAccountsReportScreen extends StatefulWidget {
  const CategorywiseAccountsReportScreen({super.key});

  @override
  State<CategorywiseAccountsReportScreen> createState() =>
      _CategorywiseAccountsReportScreenState();
}

class _CategorywiseAccountsReportScreenState
    extends State<CategorywiseAccountsReportScreen> {
  static final DateFormat _dateFormat = DateFormat('dd, MMM yy');

  late final CategorywiseAccountsReportBloc _bloc =
      CategorywiseAccountsReportBloc(
        reportRepository: RepositoryProvider.of<ReportRepository>(context),
      );

  DateTime _endDate = DateTime.now();
  DateTime _startDate = DateTime.utc(DateTime.now().year, 1, 1);

  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  void dispose() {
    unawaited(_bloc.close());
    super.dispose();
  }

  void _reload() => _bloc.add(
    CategorywiseAccountsReportLoad(
      input: GetCategoryReportInput(startDate: _startDate, endDate: _endDate),
    ),
  );

  Future<void> _refresh() {
    final Future<void> settled = waitForState<CategorywiseAccountsReportState>(
      _bloc.stream,
      (CategorywiseAccountsReportState state) =>
          state is! CategorywiseAccountsReportLoading,
    );
    _reload();
    return settled;
  }

  Future<void> _chooseDateRange() async {
    final DateTimeRange? range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      initialDateRange: DateTimeRange(start: _startDate, end: _endDate),
    );
    if (range == null || !mounted) {
      return;
    }
    setState(() {
      _startDate = range.start;
      _endDate = range.end;
    });
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<
      CategorywiseAccountsReportBloc,
      CategorywiseAccountsReportState
    >(
      bloc: _bloc,
      builder: (BuildContext context, CategorywiseAccountsReportState state) =>
          PiggyScaffold(
            title: 'Categorywise Accounts',
            largeTitle: false,
            onRefresh: _refresh,
            actions: <Widget>[
              PiggyIconButton(
                tooltip: 'Choose date range',
                icon: const Icon(Icons.date_range),
                onPressed: () => unawaited(_chooseDateRange()),
              ),
            ],
            slivers: <Widget>[
              SliverToBoxAdapter(child: _periodHeader(context)),
              ..._body(context, state),
            ],
          ),
    );
  }

  Widget _periodHeader(BuildContext context) {
    final PiggyTokens tokens = PiggyTokens.of(context);
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        tokens.spacing.xl,
        tokens.spacing.l,
        tokens.spacing.xl,
        tokens.spacing.s,
      ),
      child: Text(
        'Expenses · ${_dateFormat.format(_startDate)} – '
        '${_dateFormat.format(_endDate)}',
        style: theme.textTheme.titleSmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }

  List<Widget> _body(
    BuildContext context,
    CategorywiseAccountsReportState state,
  ) {
    final PiggyTokens tokens = PiggyTokens.of(context);
    if (state is CategorywiseAccountsReportError) {
      return <Widget>[
        SliverFillRemaining(
          hasScrollBody: false,
          child: PiggyErrorState(
            message: 'The report could not be loaded.',
            onRetry: _reload,
          ),
        ),
      ];
    }
    if (state is! CategorywiseAccountsReportLoaded) {
      return <Widget>[
        SliverToBoxAdapter(
          child: PiggySkeleton(
            child: Column(
              children: <Widget>[
                for (int index = 0; index < 3; index++)
                  const PiggySection(
                    header: 'Category',
                    children: <Widget>[
                      PiggyListTile(
                        title: Text('Account name'),
                        trailing: Text('0,000.00'),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ];
    }
    if (state.result.isEmpty) {
      return const <Widget>[
        SliverFillRemaining(
          hasScrollBody: false,
          child: PiggyEmptyState(
            title: 'Nothing to report',
            message: 'No expenses were recorded in this period.',
            icon: Icons.insights_outlined,
          ),
        ),
      ];
    }
    return <Widget>[
      SliverPadding(
        padding: EdgeInsets.only(bottom: tokens.spacing.l),
        sliver: SliverToBoxAdapter(
          child: CategorywiseAccountsList(items: state.result),
        ),
      ),
    ];
  }
}
