import 'dart:async';
import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:piggy_flutter/blocs/categorywise_recent_months_report/bloc.dart';
import 'package:piggy_flutter/design_system/design_system.dart';
import 'package:piggy_flutter/models/category_wise_recent_months_report_item.dart';
import 'package:piggy_flutter/repositories/repositories.dart';
import 'package:piggy_flutter/utils/common.dart';
import 'package:piggy_flutter/widgets/tab_page.dart';

/// Per-category totals of the last three months: a donut of this month's
/// categories, monthly bars and the full table as a drill-down.
class CategoryWiseRecentMonthsReportScreen extends StatefulWidget {
  const CategoryWiseRecentMonthsReportScreen({
    super.key,
    this.animationController,
  });

  /// Unused; kept so existing callers still compile.
  final AnimationController? animationController;

  static const String routeName =
      '/reports/categorywise-recent-months-report-screen';

  /// Column titles of the three monthly datasets, oldest first.
  static const List<String> monthLabels = <String>[
    '3 Months Ago',
    'Last Month',
    'This Month',
  ];

  @override
  State<CategoryWiseRecentMonthsReportScreen> createState() =>
      _CategoryWiseRecentMonthsReportScreenState();
}

class _CategoryWiseRecentMonthsReportScreenState
    extends State<CategoryWiseRecentMonthsReportScreen> {
  late final CategorywiseRecentMonthsReportBloc _bloc =
      CategorywiseRecentMonthsReportBloc(
        reportRepository: RepositoryProvider.of<ReportRepository>(context),
      );

  @override
  void initState() {
    super.initState();
    _bloc.add(CategorywiseRecentMonthsReportLoad());
  }

  @override
  void dispose() {
    unawaited(_bloc.close());
    super.dispose();
  }

  void _reload() => _bloc.add(CategorywiseRecentMonthsReportLoad());

  Future<void> _refresh() {
    final Future<void> settled =
        waitForState<CategorywiseRecentMonthsReportState>(
          _bloc.stream,
          (CategorywiseRecentMonthsReportState state) =>
              state is! CategorywiseRecentMonthsReportLoading,
        );
    _reload();
    return settled;
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<
      CategorywiseRecentMonthsReportBloc,
      CategorywiseRecentMonthsReportState
    >(
      bloc: _bloc,
      builder:
          (BuildContext context, CategorywiseRecentMonthsReportState state) =>
              PiggyScaffold(
                title: 'Categorywise Recent Months',
                largeTitle: false,
                onRefresh: _refresh,
                slivers: _body(context, state),
              ),
    );
  }

  List<Widget> _body(
    BuildContext context,
    CategorywiseRecentMonthsReportState state,
  ) {
    final PiggyTokens tokens = PiggyTokens.of(context);
    if (state is CategorywiseRecentMonthsReportError) {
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
    if (state is! CategorywiseRecentMonthsReportLoaded) {
      return <Widget>[
        SliverPadding(
          padding: EdgeInsets.all(tokens.spacing.l),
          sliver: SliverToBoxAdapter(
            child: PiggySkeleton(
              child: Column(
                children: <Widget>[
                  for (int index = 0; index < 2; index++)
                    Padding(
                      padding: EdgeInsets.only(bottom: tokens.spacing.l),
                      child: const PiggyCard(
                        child: SizedBox(
                          height: 180,
                          child: Center(child: Text('Loading report')),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ];
    }
    final ReportData data = ReportData.from(state.result);
    if (data.isEmpty) {
      return const <Widget>[
        SliverFillRemaining(
          hasScrollBody: false,
          child: PiggyEmptyState(
            title: 'Nothing to report',
            message: 'No category had activity in the last three months.',
            icon: Icons.insights_outlined,
          ),
        ),
      ];
    }
    return <Widget>[
      SliverPadding(
        padding: EdgeInsets.all(tokens.spacing.l),
        sliver: SliverList.list(
          children: <Widget>[
            PiggyEntrance(child: CategoryDonutCard(data: data)),
            SizedBox(height: tokens.spacing.l),
            PiggyEntrance(index: 1, child: MonthlyBarsCard(data: data)),
            SizedBox(height: tokens.spacing.l),
            PiggyEntrance(
              index: 2,
              child: _ReportTableCard(items: state.result),
            ),
          ],
        ),
      ),
    ];
  }
}

/// Chart-ready view of the report: absolute totals per category and month.
@immutable
class ReportData {
  const ReportData({required this.categories, required this.monthTotals});

  factory ReportData.from(List<CategoryWiseRecentMonthsReportItem> items) {
    final int months = CategoryWiseRecentMonthsReportScreen.monthLabels.length;
    double total(CategoryWiseRecentMonthsReportItem item, int month) =>
        month < item.datasets.length
        ? (item.datasets[month].total ?? 0).abs()
        : 0;
    final List<({String name, double thisMonth})> categories =
        <({String name, double thisMonth})>[
          for (final CategoryWiseRecentMonthsReportItem item in items)
            if (total(item, months - 1) > 0)
              (
                name: item.categoryName ?? '',
                thisMonth: total(item, months - 1),
              ),
        ]..sort((a, b) => b.thisMonth.compareTo(a.thisMonth));
    return ReportData(
      categories: categories,
      monthTotals: <double>[
        for (int month = 0; month < months; month++)
          items.fold<double>(
            0,
            (double sum, CategoryWiseRecentMonthsReportItem item) =>
                sum + total(item, month),
          ),
      ],
    );
  }

  /// This month's categories with activity, largest first.
  final List<({String name, double thisMonth})> categories;

  /// The sum of all categories per month, oldest first.
  final List<double> monthTotals;

  bool get isEmpty => monthTotals.every((double total) => total <= 0);

  /// The donut slices: the largest categories plus one "Other" slice.
  List<({String name, double value})> slices({int maxSlices = 5}) {
    if (categories.length <= maxSlices) {
      return <({String name, double value})>[
        for (final c in categories) (name: c.name, value: c.thisMonth),
      ];
    }
    final double other = categories
        .skip(maxSlices - 1)
        .fold<double>(0, (double sum, c) => sum + c.thisMonth);
    return <({String name, double value})>[
      for (final c in categories.take(maxSlices - 1))
        (name: c.name, value: c.thisMonth),
      (name: 'Other', value: other),
    ];
  }
}

/// Distinct theme-derived colors for chart series.
List<Color> chartPalette(BuildContext context, int count) {
  final ColorScheme colors = Theme.of(context).colorScheme;
  final PiggyTokens tokens = PiggyTokens.of(context);
  final List<Color> base = <Color>[
    colors.primary,
    tokens.expense,
    tokens.transfer,
    tokens.income,
    colors.tertiary,
    colors.secondary,
  ];
  return <Color>[
    for (int index = 0; index < count; index++)
      index < base.length
          ? base[index]
          : HSLColor.fromColor(colors.primary)
                .withHue(
                  (HSLColor.fromColor(colors.primary).hue + index * 47) % 360,
                )
                .toColor(),
  ];
}

Duration _chartDuration(BuildContext context) =>
    PiggyEntrance.reduceMotionOf(context)
    ? Duration.zero
    : const Duration(milliseconds: 250);

class _ChartCard extends StatelessWidget {
  const _ChartCard({required this.title, this.subtitle, required this.child});

  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final PiggyTokens tokens = PiggyTokens.of(context);
    final ThemeData theme = Theme.of(context);
    return PiggyCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Semantics(
            header: true,
            child: Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (subtitle != null)
            Text(
              subtitle!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          SizedBox(height: tokens.spacing.l),
          child,
        ],
      ),
    );
  }
}

/// This month's spending split by category.
class CategoryDonutCard extends StatelessWidget {
  const CategoryDonutCard({super.key, required this.data});

  final ReportData data;

  static const double chartHeight = 200;

  @override
  Widget build(BuildContext context) {
    final PiggyTokens tokens = PiggyTokens.of(context);
    final ThemeData theme = Theme.of(context);
    final List<({String name, double value})> slices = data.slices();
    final List<Color> colors = chartPalette(context, slices.length);
    final double total = slices.fold<double>(
      0,
      (double sum, s) => sum + s.value,
    );

    return _ChartCard(
      title: 'This month by category',
      subtitle: 'Total ${total.toMoney()}',
      child: slices.isEmpty
          ? Text(
              'No category activity this month.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            )
          : Semantics(
              label:
                  'Category split this month. ${slices.map((s) => '${s.name}: ${s.value.toMoney()}').join('. ')}',
              child: ExcludeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    RepaintBoundary(
                      child: SizedBox(
                        height: chartHeight,
                        child: PieChart(
                          PieChartData(
                            centerSpaceRadius: chartHeight / 4,
                            sectionsSpace: 2,
                            pieTouchData: PieTouchData(enabled: false),
                            sections: <PieChartSectionData>[
                              for (
                                int index = 0;
                                index < slices.length;
                                index++
                              )
                                PieChartSectionData(
                                  value: slices[index].value,
                                  color: colors[index],
                                  radius: chartHeight / 5,
                                  showTitle: false,
                                ),
                            ],
                          ),
                          duration: _chartDuration(context),
                        ),
                      ),
                    ),
                    SizedBox(height: tokens.spacing.l),
                    for (int index = 0; index < slices.length; index++)
                      Padding(
                        padding: EdgeInsets.symmetric(
                          vertical: tokens.spacing.xs,
                        ),
                        child: Row(
                          children: <Widget>[
                            Container(
                              width: 12,
                              height: 12,
                              decoration: BoxDecoration(
                                color: colors[index],
                                shape: BoxShape.circle,
                              ),
                            ),
                            SizedBox(width: tokens.spacing.s),
                            Expanded(
                              child: Text(
                                slices[index].name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodyMedium,
                              ),
                            ),
                            Text(
                              '${(slices[index].value / total * 100).round()}%'
                              ' · ${slices[index].value.toMoney()}',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontFeatures: const <FontFeature>[
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
    );
  }
}

/// Total of all categories per month.
class MonthlyBarsCard extends StatelessWidget {
  const MonthlyBarsCard({super.key, required this.data});

  final ReportData data;

  static const double chartHeight = 180;

  @override
  Widget build(BuildContext context) {
    final PiggyTokens tokens = PiggyTokens.of(context);
    final ThemeData theme = Theme.of(context);
    const List<String> labels =
        CategoryWiseRecentMonthsReportScreen.monthLabels;
    final double maxValue = data.monthTotals.fold<double>(0, math.max);
    final TextStyle? labelStyle = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final double labelHeight =
        MediaQuery.textScalerOf(context).scale(labelStyle?.fontSize ?? 12) *
            1.5 +
        tokens.spacing.s;

    return _ChartCard(
      title: 'Monthly totals',
      subtitle: 'All categories',
      child: Semantics(
        label:
            'Monthly totals. ${<String>[for (int i = 0; i < labels.length; i++) '${labels[i]}: ${data.monthTotals[i].toMoney()}'].join('. ')}',
        child: ExcludeSemantics(
          child: RepaintBoundary(
            child: SizedBox(
              height: chartHeight,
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
                                labels[value.toInt()],
                                style: labelStyle,
                              ),
                            ),
                      ),
                    ),
                  ),
                  barGroups: <BarChartGroupData>[
                    for (int index = 0; index < labels.length; index++)
                      BarChartGroupData(
                        x: index,
                        barRods: <BarChartRodData>[
                          BarChartRodData(
                            toY: data.monthTotals[index],
                            color: index == labels.length - 1
                                ? theme.colorScheme.primary
                                : theme.colorScheme.primary.withValues(
                                    alpha: 0.45,
                                  ),
                            width: 28,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(6),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
                duration: _chartDuration(context),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The full per-category table, kept as the drill-down below the charts.
class _ReportTableCard extends StatelessWidget {
  const _ReportTableCard({required this.items});

  final List<CategoryWiseRecentMonthsReportItem> items;

  @override
  Widget build(BuildContext context) {
    final PiggyTokens tokens = PiggyTokens.of(context);
    final ThemeData theme = Theme.of(context);
    String cell(CategoryWiseRecentMonthsReportItem item, int month) =>
        month < item.datasets.length
        ? item.datasets[month].total.toMoney()
        : '';
    return PiggyCard(
      padding: EdgeInsets.symmetric(vertical: tokens.spacing.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: EdgeInsets.symmetric(horizontal: tokens.spacing.l),
            child: Semantics(
              header: true,
              child: Text(
                'By category',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              onSelectAll: (b) {},
              sortColumnIndex: 0,
              sortAscending: true,
              columns: <DataColumn>[
                const DataColumn(label: Text('Category')),
                for (final String label
                    in CategoryWiseRecentMonthsReportScreen.monthLabels)
                  DataColumn(label: Text(label), numeric: true),
              ],
              rows: <DataRow>[
                for (final CategoryWiseRecentMonthsReportItem item in items)
                  DataRow(
                    cells: <DataCell>[
                      DataCell(Text(item.categoryName ?? '')),
                      for (
                        int month = 0;
                        month <
                            CategoryWiseRecentMonthsReportScreen
                                .monthLabels
                                .length;
                        month++
                      )
                        DataCell(Text(cell(item, month))),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
