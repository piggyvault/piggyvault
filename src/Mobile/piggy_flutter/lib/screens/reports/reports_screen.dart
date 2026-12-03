import 'package:material_ui/material_ui.dart';
import 'package:piggy_flutter/design_system/design_system.dart';
import 'package:piggy_flutter/screens/reports/categorywise_accounts_report_screen.dart';

import 'categorywise_recent_months_report_screen.dart';

/// Entry point to the reports.
class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return PiggyScaffold(
      title: 'Reports',
      slivers: <Widget>[
        SliverToBoxAdapter(
          child: PiggyEntrance(
            child: PiggySection(
              header: 'Spending',
              children: <Widget>[
                PiggyListTile(
                  leading: Icon(
                    Icons.pie_chart_outline,
                    color: theme.colorScheme.primary,
                  ),
                  title: const Text('Monthly Categorywise'),
                  subtitle: const Text('Last 3 Months'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push<void>(
                    MaterialPageRoute<void>(
                      builder: (BuildContext context) =>
                          const CategoryWiseRecentMonthsReportScreen(),
                    ),
                  ),
                ),
                PiggyListTile(
                  leading: Icon(
                    Icons.account_balance_wallet_outlined,
                    color: theme.colorScheme.primary,
                  ),
                  title: const Text('Categorywise Accounts'),
                  subtitle: const Text('Expenses'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push<void>(
                    MaterialPageRoute<void>(
                      builder: (BuildContext context) =>
                          const CategorywiseAccountsReportScreen(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
