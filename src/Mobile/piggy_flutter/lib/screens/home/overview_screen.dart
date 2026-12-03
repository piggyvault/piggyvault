import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:piggy_flutter/blocs/transaction_summary/transaction_summary.dart';
import 'package:piggy_flutter/design_system/design_system.dart';
import 'package:piggy_flutter/models/models.dart';
import 'package:piggy_flutter/utils/common.dart';
import 'package:piggy_flutter/widgets/tab_page.dart';

/// The Overview tab: this month's income / expense chart and summary, and
/// overall balances, driven by [TransactionSummaryBloc].
class OverviewScreen extends StatelessWidget {
  const OverviewScreen({super.key});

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

  static Future<void> _refresh(BuildContext context) {
    final TransactionSummaryBloc bloc = context.read<TransactionSummaryBloc>();
    bloc.add(RefreshTransactionSummary());
    return waitForState<TransactionSummaryState>(
      bloc.stream,
      (TransactionSummaryState state) =>
          state is TransactionSummaryLoaded || state is TransactionSummaryError,
    );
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
        OverviewChartSection(summary: state.summary, month: month),
        OverviewMonthSection(summary: state.summary),
        OverviewBalanceSection(summary: state.summary),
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
              OverviewChartSection(
                summary: _placeholder,
                month: month,
                placeholder: true,
              ),
              OverviewMonthSection(summary: _placeholder),
              OverviewBalanceSection(summary: _placeholder),
            ],
          ),
        ),
      ),
    ];
  }
}

/// This month's income vs expense chart on a solid card.
class OverviewChartSection extends StatelessWidget {
  const OverviewChartSection({
    super.key,
    required this.summary,
    required this.month,
    this.placeholder = false,
  });

  final TransactionSummary summary;
  final String month;

  /// Reserves the chart's space without drawing it (for skeletons).
  final bool placeholder;

  static const double chartHeight = 180;

  bool get _hasActivity =>
      (summary.userIncome ?? 0) != 0 ||
      (summary.userExpense ?? 0) != 0 ||
      (summary.tenantIncome ?? 0) != 0 ||
      (summary.tenantExpense ?? 0) != 0;

  @override
  Widget build(BuildContext context) {
    final PiggyTokens tokens = PiggyTokens.of(context);
    final Widget content;
    if (placeholder) {
      content = const SizedBox(height: chartHeight, width: double.infinity);
    } else if (!_hasActivity) {
      content = const PiggyEmptyState(
        title: 'No activity this month',
        message: 'Income and expenses you record this month appear here.',
        icon: Icons.bar_chart,
      );
    } else {
      content = SpendingChart(summary: summary);
    }
    return PiggySection(
      header: 'This month · $month',
      children: <Widget>[
        Padding(padding: EdgeInsets.all(tokens.spacing.l), child: content),
      ],
    );
  }
}

/// Grouped bar chart of income and expense for the user and the family.
class SpendingChart extends StatelessWidget {
  const SpendingChart({super.key, required this.summary});

  final TransactionSummary summary;

  @override
  Widget build(BuildContext context) {
    final PiggyTokens tokens = PiggyTokens.of(context);
    final ThemeData theme = Theme.of(context);
    final String symbol = summary.currencySymbol ?? '';
    final List<({String label, double income, double expense})> groups =
        <({String label, double income, double expense})>[
          (
            label: 'You',
            income: (summary.userIncome ?? 0).abs(),
            expense: (summary.userExpense ?? 0).abs(),
          ),
          (
            label: 'Family',
            income: (summary.tenantIncome ?? 0).abs(),
            expense: (summary.tenantExpense ?? 0).abs(),
          ),
        ];
    final double maxValue = groups.fold<double>(
      0,
      (double value, ({String label, double income, double expense}) group) =>
          math.max(value, math.max(group.income, group.expense)),
    );
    final TextStyle? labelStyle = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final double labelHeight =
        MediaQuery.textScalerOf(context).scale(labelStyle?.fontSize ?? 12) *
            1.5 +
        tokens.spacing.s;
    final String description = groups
        .map(
          (({String label, double income, double expense}) group) =>
              '${group.label}: income ${group.income.toMoney()} $symbol, '
              'expense ${group.expense.toMoney()} $symbol',
        )
        .join('. ');

    BarChartRodData rod(double value, Color color) => BarChartRodData(
      toY: value,
      color: color,
      width: 20,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
    );

    return Semantics(
      label: 'Income and expense this month. $description',
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            RepaintBoundary(
              child: SizedBox(
                height: OverviewChartSection.chartHeight,
                child: BarChart(
                  BarChartData(
                    maxY: maxValue <= 0 ? 1 : maxValue * 1.15,
                    alignment: BarChartAlignment.spaceAround,
                    barTouchData: const BarTouchData(enabled: false),
                    borderData: FlBorderData(show: false),
                    gridData: FlGridData(
                      drawVerticalLine: false,
                      getDrawingHorizontalLine: (double value) => FlLine(
                        color: theme.colorScheme.outlineVariant,
                        strokeWidth: 1,
                      ),
                    ),
                    titlesData: FlTitlesData(
                      leftTitles: const AxisTitles(),
                      rightTitles: const AxisTitles(),
                      topTitles: const AxisTitles(),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: labelHeight,
                          getTitlesWidget: (double value, TitleMeta meta) =>
                              SideTitleWidget(
                                meta: meta,
                                child: Text(
                                  groups[value.toInt()].label,
                                  style: labelStyle,
                                ),
                              ),
                        ),
                      ),
                    ),
                    barGroups: <BarChartGroupData>[
                      for (int index = 0; index < groups.length; index++)
                        BarChartGroupData(
                          x: index,
                          barsSpace: tokens.spacing.s,
                          barRods: <BarChartRodData>[
                            rod(groups[index].income, tokens.income),
                            rod(groups[index].expense, tokens.expense),
                          ],
                        ),
                    ],
                  ),
                  duration: PiggyEntrance.reduceMotionOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 250),
                ),
              ),
            ),
            SizedBox(height: tokens.spacing.m),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: tokens.spacing.xl,
              runSpacing: tokens.spacing.s,
              children: <Widget>[
                _LegendItem(color: tokens.income, label: 'Income'),
                _LegendItem(color: tokens.expense, label: 'Expense'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final PiggyTokens tokens = PiggyTokens.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        SizedBox(width: tokens.spacing.s),
        Text(label, style: Theme.of(context).textTheme.bodyMedium),
      ],
    );
  }
}

/// This month's income, expense and savings for the user and the family.
class OverviewMonthSection extends StatelessWidget {
  const OverviewMonthSection({super.key, required this.summary});

  final TransactionSummary summary;

  @override
  Widget build(BuildContext context) {
    final String symbol = summary.currencySymbol ?? '';
    return PiggySection(
      header: 'Income & expense',
      children: <Widget>[
        OverviewAmountRow(
          label: 'Your income',
          amount: '${summary.userIncome.toMoney()} $symbol',
          type: PiggyAmountType.income,
        ),
        OverviewAmountRow(
          label: 'Your expense',
          amount: '${summary.userExpense.toMoney()} $symbol',
          type: PiggyAmountType.expense,
        ),
        OverviewAmountRow(
          label: 'You saved',
          amount: '${summary.userSaved.toMoney()} $symbol',
          type: PiggyAmountText.typeForValue(summary.userSaved ?? 0),
        ),
        OverviewAmountRow(
          label: 'Family income',
          amount: '${summary.tenantIncome.toMoney()} $symbol',
          type: PiggyAmountType.income,
        ),
        OverviewAmountRow(
          label: 'Family expense',
          amount: '${summary.tenantExpense.toMoney()} $symbol',
          type: PiggyAmountType.expense,
        ),
        OverviewAmountRow(
          label: 'Family saved',
          amount: '${summary.tenantSaved.toMoney()} $symbol',
          type: PiggyAmountText.typeForValue(summary.tenantSaved ?? 0),
        ),
      ],
    );
  }
}

/// Overall balances, contribution and family transaction count.
class OverviewBalanceSection extends StatelessWidget {
  const OverviewBalanceSection({super.key, required this.summary});

  final TransactionSummary summary;

  @override
  Widget build(BuildContext context) {
    final String symbol = summary.currencySymbol ?? '';
    return PiggySection(
      header: 'Balance',
      children: <Widget>[
        OverviewAmountRow(
          label: 'Your balance',
          amount: '${summary.userNetWorth.toMoney()} $symbol',
        ),
        OverviewAmountRow(
          label: 'Family balance',
          amount: '${summary.tenantNetWorth.toMoney()} $symbol',
        ),
        OverviewAmountRow(
          label: 'Your contribution',
          amount: summary.networthPercentage ?? '-',
        ),
        OverviewAmountRow(
          label: 'Family transactions',
          amount: '${summary.totalFamilyTransactionsCount ?? 0}',
        ),
      ],
    );
  }
}

/// A labelled amount row.
class OverviewAmountRow extends StatelessWidget {
  const OverviewAmountRow({
    super.key,
    required this.label,
    required this.amount,
    this.type = PiggyAmountType.neutral,
  });

  final String label;
  final String amount;
  final PiggyAmountType type;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: PiggyListTile(
        title: Text(label),
        trailing: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.sizeOf(context).width * 0.45,
          ),
          child: PiggyAmountText(
            amount,
            type: type,
            alignment: AlignmentDirectional.centerEnd,
          ),
        ),
      ),
    );
  }
}
