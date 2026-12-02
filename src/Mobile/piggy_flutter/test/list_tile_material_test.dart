import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:piggy_flutter/models/models.dart';
import 'package:piggy_flutter/screens/reports/categorywise_accounts_list.dart';
import 'package:piggy_flutter/widgets/transaction_list.dart';

void main() {
  testWidgets('transaction group tiles render over a colored surface', (
    tester,
  ) async {
    final group = TransactionGroupItem(
      title: 'Today',
      groupby: TransactionsGroupBy.Date,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Container(
            color: Colors.white,
            child: TransactionList(items: [group]),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
  });

  testWidgets('category report tiles render over a colored surface', (
    tester,
  ) async {
    final item = CategoryReportGroupedListItem(categoryName: 'Groceries');

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Container(
            color: Colors.white,
            child: CategorywiseAccountsList(items: [item]),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
  });
}
