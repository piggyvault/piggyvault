import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:piggy_flutter/screens/transaction/transaction_form.dart';

void main() {
  testWidgets('transaction form route uses fade and slide transitions', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () {
                Navigator.of(context).push(
                  transactionFormRoute<void>(
                    builder: (_) =>
                        const Scaffold(body: Text('Transaction form')),
                  ),
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    final route = ModalRoute.of(tester.element(find.text('Transaction form')))!;
    expect(route.transitionDuration, const Duration(milliseconds: 240));
    expect(route.reverseTransitionDuration, const Duration(milliseconds: 200));
    expect(find.byType(FadeTransition), findsOneWidget);
    expect(find.byType(SlideTransition), findsOneWidget);
  });
}
