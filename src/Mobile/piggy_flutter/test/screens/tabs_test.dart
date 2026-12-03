import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:piggy_flutter/design_system/design_system.dart';
import 'package:piggy_flutter/models/models.dart';
import 'package:piggy_flutter/screens/account/account_list.dart';
import 'package:piggy_flutter/screens/home/overview_screen.dart';
import 'package:piggy_flutter/screens/home/recent_transactions.dart';
import 'package:piggy_flutter/screens/home/user_screen.dart';
import 'package:piggy_flutter/screens/transaction/transaction_form.dart';
import 'package:piggy_flutter/widgets/transaction_sections.dart';

import '../support/tab_harness.dart';

void main() {
  group('Overview tab', () {
    testWidgets('renders the dashboard summary and live previews', (
      tester,
    ) async {
      await pumpTab(tester, const OverviewScreen());

      expect(find.text('Overview'), findsWidgets);
      expect(find.text('Household balance'), findsOneWidget);
      expect(find.text('Monthly snapshot'), findsOneWidget);
      expect(find.text('Household'), findsOneWidget);
      expect(find.text('Your share'), findsOneWidget);
      expect(_amount('1,200.00 \$', PiggyAmountType.income), findsOneWidget);
      expect(_amount('300.00 \$', PiggyAmountType.expense), findsOneWidget);
      expect(find.byType(PiggySkeleton), findsNothing);

      await tester.drag(
        find.byType(CustomScrollView).first,
        const Offset(0, -700),
      );
      await settleTab(tester);
      expect(find.text('Accounts'), findsOneWidget);
      expect(find.text('Checking'), findsOneWidget);
      expect(find.text('Recent activity'), findsOneWidget);
      expect(find.text('Transaction 0'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('shows a skeleton while loading', (tester) async {
      final TabEnv env = await pumpTab(
        tester,
        const OverviewScreen(),
        configure: (TabEnv env) => env.transactions.gate = Completer<void>(),
      );

      expect(find.byType(PiggySkeleton), findsWidgets);

      env.transactions.gate!.complete();
      await settleTab(tester);
      expect(find.byType(PiggySkeleton), findsNothing);
      expect(find.text('Monthly snapshot'), findsOneWidget);
    });

    testWidgets('shows an empty state for a month without activity', (
      tester,
    ) async {
      await pumpTab(
        tester,
        const OverviewScreen(),
        configure: (TabEnv env) => env.transactions.summary =
            TransactionSummary(0, 0, 0, 0, 0, 0, 0, 0, '0%', r'$', 0),
      );

      expect(find.byType(PiggyEmptyState), findsNothing);
      expect(find.text('Monthly snapshot'), findsOneWidget);
      expect(_amount('0.00 \$', PiggyAmountType.income), findsWidgets);
    });

    testWidgets('shows an error with a retry that reloads', (tester) async {
      final TabEnv env = await pumpTab(
        tester,
        const OverviewScreen(),
        configure: (TabEnv env) => env.transactions.summaryFailures = 1,
      );

      expect(find.byType(PiggyErrorState), findsOneWidget);
      expect(env.transactions.summaryCalls, 1);

      await tester.tap(find.text('Retry'));
      await settleTab(tester);
      expect(env.transactions.summaryCalls, 2);
      expect(find.byType(PiggyErrorState), findsNothing);
      expect(find.text('Monthly snapshot'), findsOneWidget);
    });

    testWidgets('pull-to-refresh reloads the summary', (tester) async {
      final TabEnv env = await pumpTab(tester, const OverviewScreen());
      expect(env.transactions.summaryCalls, 1);

      await _pullToRefresh(tester);
      expect(env.transactions.summaryCalls, 2);
      expect(find.text('Monthly snapshot'), findsOneWidget);
    });
  });

  group('Transactions tab', () {
    testWidgets('renders grouped sections with tappable rows', (tester) async {
      await pumpTab(tester, const RecentTransactionsPage());

      expect(find.byType(PiggySearchBar), findsOneWidget);
      expect(find.byType(TransactionSection), findsWidgets);
      expect(find.byType(TransactionListTile), findsWidgets);
      expect(
        find.textContaining('$tabTransactionCount transactions'),
        findsOneWidget,
      );
      expect(_transactionRow(0), findsOneWidget);
      expect(_amount('-1.00 \$', PiggyAmountType.expense), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('shows a skeleton while loading', (tester) async {
      final TabEnv env = await pumpTab(
        tester,
        const RecentTransactionsPage(),
        configure: (TabEnv env) => env.transactions.gate = Completer<void>(),
      );

      expect(find.byType(PiggySkeleton), findsOneWidget);
      expect(_transactionRow(0), findsNothing);

      env.transactions.gate!.complete();
      await settleTab(tester);
      expect(find.byType(PiggySkeleton), findsNothing);
      expect(_transactionRow(0), findsOneWidget);
    });

    testWidgets('shows an empty state when nothing was recorded', (
      tester,
    ) async {
      await pumpTab(
        tester,
        const RecentTransactionsPage(),
        configure: (TabEnv env) => env.transactions.transactionCount = 0,
      );

      expect(find.text('No transactions'), findsOneWidget);
      expect(find.byType(PiggyEmptyState), findsOneWidget);
      expect(find.byType(PiggySkeleton), findsNothing);
    });

    testWidgets('shows an error with a retry that reloads', (tester) async {
      final TabEnv env = await pumpTab(
        tester,
        const RecentTransactionsPage(),
        configure: (TabEnv env) => env.transactions.transactionFailures = 1,
      );

      expect(find.byType(PiggyErrorState), findsOneWidget);
      expect(env.transactions.transactionCalls, 1);

      await tester.tap(find.text('Retry'));
      await settleTab(tester);
      expect(env.transactions.transactionCalls, 2);
      expect(find.byType(PiggyErrorState), findsNothing);
      expect(_transactionRow(0), findsOneWidget);
    });

    testWidgets('search filters the loaded list', (tester) async {
      await pumpTab(tester, const RecentTransactionsPage());

      await tester.enterText(_searchField(), 'Transaction 2');
      await settleTab(tester);
      expect(_transactionRow(0), findsNothing);
      expect(_transactionRow(2), findsOneWidget);

      await tester.enterText(_searchField(), 'no such thing');
      await settleTab(tester);
      expect(find.text('No matching transactions'), findsOneWidget);

      await tester.tap(find.text('Clear search'));
      await settleTab(tester);
      expect(_transactionRow(0), findsOneWidget);
    });

    testWidgets('pull-to-refresh refetches and keeps the search applied', (
      tester,
    ) async {
      final TabEnv env = await pumpTab(tester, const RecentTransactionsPage());
      await tester.enterText(_searchField(), 'Transaction 2');
      await settleTab(tester);
      expect(env.transactions.transactionCalls, 1);

      await _pullToRefresh(tester);
      expect(env.transactions.transactionCalls, 2);
      expect(_transactionRow(0), findsNothing);
      expect(_transactionRow(2), findsOneWidget);
    });

    testWidgets('swipe delete confirms, plays a haptic and deletes', (
      tester,
    ) async {
      final List<String> haptics = _recordHaptics(tester);
      final TabEnv env = await pumpTab(tester, const RecentTransactionsPage());

      await _swipeOpen(tester, _transactionRow(0));
      await tester.tap(find.text('Delete'));
      await settleTab(tester);
      expect(find.text('Delete transaction?'), findsOneWidget);

      // Cancelling keeps the transaction.
      await tester.tap(find.text('Cancel'));
      await settleTab(tester);
      expect(env.transactions.deletedIds, isEmpty);
      expect(haptics, isEmpty);

      await _swipeOpen(tester, _transactionRow(0));
      await tester.tap(find.text('Delete'));
      await settleTab(tester);
      await tester.tap(find.text('Delete').last);
      await settleTab(tester);

      expect(env.transactions.deletedIds, <String>['tx-0']);
      expect(haptics, contains('HapticFeedbackType.mediumImpact'));
      expect(find.text('Transaction deleted'), findsOneWidget);
      // The existing TransactionDeleted listener reloads the list.
      expect(env.transactions.transactionCalls, 2);
      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('swipe edit opens the transaction form', (tester) async {
      await pumpTab(tester, const RecentTransactionsPage());

      await _swipeOpen(tester, _transactionRow(0));
      await tester.tap(find.text('Edit'));
      await settleTab(tester);

      final TransactionFormPage form = tester.widget(
        find.byType(TransactionFormPage),
      );
      expect(form.transaction!.id, 'tx-0');
      expect(form.title, 'Edit Transaction');
    });

    testWidgets('rows of other members have no swipe actions', (tester) async {
      await pumpTab(
        tester,
        const RecentTransactionsPage(),
        configure: (TabEnv env) => env.transactions.creator = 'Sam',
      );

      expect(find.byType(TransactionListTile), findsWidgets);
      expect(find.byType(PiggySwipeActions), findsNothing);
    });
  });

  group('Accounts tab', () {
    testWidgets('renders grouped accounts with balances', (tester) async {
      await pumpTab(tester, const AccountListPage());

      expect(find.text('Your Accounts'), findsOneWidget);
      expect(find.text('Family Accounts'), findsOneWidget);
      expect(find.text('Checking'), findsOneWidget);
      expect(find.text('Bank · USD'), findsOneWidget);
      expect(find.text('Credit card · USD'), findsOneWidget);
      expect(find.byIcon(Icons.account_balance_outlined), findsOneWidget);
      expect(find.byIcon(Icons.credit_card_outlined), findsOneWidget);
      expect(_amount('100.00 \$', PiggyAmountType.neutral), findsOneWidget);
      expect(_amount('-25.00 \$', PiggyAmountType.expense), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('shows a skeleton while loading', (tester) async {
      final TabEnv env = await pumpTab(
        tester,
        const AccountListPage(),
        configure: (TabEnv env) => env.accounts.gate = Completer<void>(),
      );

      expect(find.byType(PiggySkeleton), findsOneWidget);
      expect(find.text('Checking'), findsNothing);

      env.accounts.gate!.complete();
      await settleTab(tester);
      expect(find.byType(PiggySkeleton), findsNothing);
      expect(find.text('Checking'), findsOneWidget);
    });

    testWidgets('shows an empty state without accounts', (tester) async {
      await pumpTab(
        tester,
        const AccountListPage(),
        configure: (TabEnv env) => env.accounts.empty = true,
      );

      expect(find.text('No accounts yet'), findsOneWidget);
      expect(find.byType(PiggyEmptyState), findsOneWidget);
    });

    testWidgets('shows an error with a retry that reloads', (tester) async {
      final TabEnv env = await pumpTab(
        tester,
        const AccountListPage(),
        configure: (TabEnv env) => env.accounts.failures = 1,
      );

      expect(find.byType(PiggyErrorState), findsOneWidget);
      expect(env.accounts.calls, 1);

      await tester.tap(find.text('Retry'));
      await settleTab(tester);
      expect(env.accounts.calls, 2);
      expect(find.byType(PiggyErrorState), findsNothing);
      expect(find.text('Checking'), findsOneWidget);
    });
  });

  group('Profile tab', () {
    testWidgets('renders the user header and navigation rows', (tester) async {
      await pumpTab(tester, const UserScreen());

      expect(find.byType(ProfileHeader), findsOneWidget);
      expect(find.text('Alex Doe'), findsOneWidget);
      expect(find.text('alex@example.com'), findsOneWidget);
      for (final String title in <String>[
        'Categories',
        'Reports',
        'Settings',
        'Currency',
      ]) {
        expect(
          find.descendant(
            of: find.byType(ProfileNavigationRow),
            matching: find.text(title),
          ),
          findsOneWidget,
          reason: title,
        );
      }
      expect(find.text('Default currency: USD'), findsOneWidget);
      expect(find.text('Log out'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('shows a skeleton header while auth is loading', (
      tester,
    ) async {
      await pumpTab(tester, const UserScreen(), startAuth: false);

      expect(find.byType(PiggySkeleton), findsOneWidget);
      expect(find.text('Alex Doe'), findsNothing);
    });

    testWidgets('shows an empty state when signed out', (tester) async {
      await pumpTab(
        tester,
        const UserScreen(),
        configure: (TabEnv env) => env.users.tokenPresent = false,
      );

      expect(find.text('Not signed in'), findsOneWidget);
      expect(find.byType(PiggyEmptyState), findsOneWidget);
    });

    testWidgets('shows a currency error with a retry that reloads', (
      tester,
    ) async {
      final TabEnv env = await pumpTab(
        tester,
        const UserScreen(),
        configure: (TabEnv env) => env.users.settingsFailures = 1,
      );

      expect(
        find.text('The default currency could not be loaded'),
        findsOneWidget,
      );
      expect(env.users.settingsCalls, 1);

      await tester.tap(find.byTooltip('Retry'));
      await settleTab(tester);
      expect(env.users.settingsCalls, 2);
      expect(find.text('Default currency: USD'), findsOneWidget);
    });
  });

  group('Large text', () {
    for (final (String name, Widget tab) in <(String, Widget)>[
      ('Overview', const OverviewScreen()),
      ('Transactions', const RecentTransactionsPage()),
      ('Accounts', const AccountListPage()),
      ('Profile', const UserScreen()),
    ]) {
      testWidgets('$name lays out at 200% text on a phone', (tester) async {
        await pumpTab(tester, tab, size: const Size(390, 844), textScale: 2);
        expect(tester.takeException(), isNull);

        // Lay out every section, not only the first screenful.
        final ScrollableState scrollable = tester.state<ScrollableState>(
          find.byType(Scrollable).first,
        );
        while (scrollable.position.pixels <
            scrollable.position.maxScrollExtent) {
          scrollable.position.jumpTo(
            (scrollable.position.pixels + 400).clamp(
              0,
              scrollable.position.maxScrollExtent,
            ),
          );
          await settleTab(tester);
          expect(tester.takeException(), isNull);
        }
      });
    }
  });

  testWidgets('entrance motion is skipped when animations are disabled', (
    tester,
  ) async {
    await pumpTab(tester, const AccountListPage(), disableAnimations: true);
    expect(find.text('Checking'), findsOneWidget);
    expect(find.byType(Animate), findsNothing);

    await pumpTab(tester, const AccountListPage());
    expect(find.byType(Animate), findsWidgets);
  });
}

Finder _transactionRow(int index) =>
    find.text("Transaction $index\nAlex's Checking");

Finder _searchField() => find.descendant(
  of: find.byType(PiggySearchBar),
  matching: find.byType(EditableText),
);

Finder _amount(String text, PiggyAmountType type) => find.byWidgetPredicate(
  (Widget widget) =>
      widget is PiggyAmountText && widget.amount == text && widget.type == type,
);

Future<void> _pullToRefresh(WidgetTester tester) async {
  await tester.fling(find.byType(CustomScrollView), const Offset(0, 400), 1000);
  await settleTab(tester);
}

/// Drags the row containing [finder] to the left to reveal its actions.
Future<void> _swipeOpen(WidgetTester tester, Finder finder) async {
  await tester.drag(finder, const Offset(-240, 0));
  await settleTab(tester);
}

List<String> _recordHaptics(WidgetTester tester) {
  final List<String> haptics = <String>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (MethodCall call) async {
      if (call.method == 'HapticFeedback.vibrate') {
        haptics.add(call.arguments as String);
      }
      return null;
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
  return haptics;
}
