import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:piggy_flutter/design_system/design_system.dart';
import 'package:piggy_flutter/models/models.dart';
import 'package:piggy_flutter/screens/reports/categorywise_accounts_list.dart';
import 'package:piggy_flutter/widgets/transaction_sections.dart';

Widget _sliverHost(Widget sliver) => MaterialApp(
  theme: PiggyTheme.light(),
  home: Scaffold(body: CustomScrollView(slivers: <Widget>[sliver])),
);

void main() {
  testWidgets('empty transaction groups render without errors', (tester) async {
    final group = TransactionGroupItem(
      title: 'Today',
      groupby: TransactionsGroupBy.date,
    );

    await tester.pumpWidget(
      _sliverHost(TransactionSectionsSliver(items: [group])),
    );
    await tester.pumpAndSettle();

    expect(find.byType(TransactionSection), findsOneWidget);
    expect(find.byType(TransactionListTile), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('transaction rows render on a rounded card surface', (
    tester,
  ) async {
    final group =
        TransactionGroupItem(title: 'Today', groupby: TransactionsGroupBy.date)
          ..transactions.add(
            Transaction(
              id: 'tx-1',
              amount: -12.5,
              balance: 87.5,
              categoryName: 'Groceries',
              description: 'Market',
              creatorUserName: 'Alex',
              accountName: 'Checking',
              accountCurrencySymbol: '\$',
              transactionTime: DateTime(2026, 12, 3).toIso8601String(),
            ),
          );

    await tester.pumpWidget(
      _sliverHost(TransactionSectionsSliver(items: [group])),
    );
    await tester.pumpAndSettle();

    final Finder row = find.byType(TransactionListTile);
    expect(row, findsOneWidget);
    expect(
      find.ancestor(of: row, matching: find.byType(PiggyCard)),
      findsOneWidget,
    );
    final Finder surfaceFinder = find.byWidgetPredicate(
      (widget) =>
          widget is Material &&
          widget.color == PiggyTokens.light.surface &&
          widget.borderRadius == PiggyTokens.light.radii.cardBorderRadius,
    );
    expect(find.ancestor(of: row, matching: surfaceFinder), findsOneWidget);
    final Material surface = tester.widget<Material>(
      find.ancestor(of: row, matching: surfaceFinder),
    );
    expect(surface.borderRadius, BorderRadius.circular(20));
    expect(surface.shape, isNull);
    expect(find.text('Groceries'), findsOneWidget);
    expect(find.text('Market\nAlex\'s Checking'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final Brightness brightness in Brightness.values) {
    testWidgets('category report tiles render in sections ($brightness)', (
      tester,
    ) async {
      final item = CategoryReportGroupedListItem(categoryName: 'Groceries')
        ..totalAmountInDefaultCurrency = 120
        ..accounts.add(
          CategoryReportGroupedListItemAccount(
            accountName: 'Checking',
            amount: 120,
            amountInDefaultCurrency: 120,
            currencyCode: 'INR',
          ),
        );

      await tester.pumpWidget(
        MaterialApp(
          theme: brightness == Brightness.dark
              ? PiggyTheme.dark()
              : PiggyTheme.light(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: CategorywiseAccountsList(items: [item]),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(PiggySection), findsOneWidget);
      expect(find.text('Groceries'), findsOneWidget);
      expect(find.text('Checking'), findsOneWidget);
      expect(find.text('120.00 INR'), findsOneWidget);
      expect(find.byType(PiggyAmountText), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    });
  }
}
