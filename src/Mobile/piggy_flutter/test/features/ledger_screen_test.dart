import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:piggy_flutter/blocs/accounts/accounts.dart';
import 'package:piggy_flutter/blocs/auth/auth.dart';
import 'package:piggy_flutter/blocs/categories/categories.dart';
import 'package:piggy_flutter/blocs/transaction/transaction.dart';
import 'package:piggy_flutter/blocs/transaction_detail/bloc.dart';
import 'package:piggy_flutter/design_system/design_system.dart';
import 'package:piggy_flutter/features/ledger/ledger_screen.dart';
import 'package:piggy_flutter/models/models.dart';
import 'package:piggy_flutter/repositories/repositories.dart';
import 'package:piggy_flutter/screens/account/account_detail.dart';
import 'package:piggy_flutter/screens/account/account_form.dart';
import 'package:piggy_flutter/screens/category/category_detail.dart';
import 'package:piggy_flutter/screens/category/category_form.dart';
import 'package:piggy_flutter/widgets/transaction_sections.dart';

void main() {
  final Account account = Account(
    'acc-1',
    'Checking',
    'Bank',
    r'$',
    1234.5,
    'USD',
    false,
  );
  final Category category = Category(id: 'cat-1', name: 'Groceries');

  group('account ledger', () {
    Widget page(_Env env, {Account? override}) => AccountDetailPage(
      account: override ?? account,
      transactionRepository: env.transactions,
      accountRepository: env.accounts,
    );

    testWidgets('shows the balance header and transaction sections', (
      tester,
    ) async {
      final _Env env = await _pump(tester, page);

      expect(find.byType(LedgerScreen), findsOneWidget);
      expect(find.text('Checking'), findsWidgets);
      expect(find.text('Current balance'), findsOneWidget);
      expect(_amount('1,234.50 \$', PiggyAmountType.income), findsOneWidget);
      expect(find.text('Bank · USD'), findsOneWidget);
      expect(find.byType(TransactionSection), findsWidgets);
      expect(find.textContaining('3 transactions'), findsOneWidget);
      expect(find.byType(PiggySkeleton), findsNothing);

      final GetTransactionsInput input = env.transactions.inputs.single;
      expect(input.type, 'account');
      expect(input.accountId, 'acc-1');
      expect(input.groupBy, TransactionsGroupBy.date);
      expect(
        input.endDate!.difference(input.startDate!),
        const Duration(days: 30),
      );
      expect(env.accounts.detailCalls, 1);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the date range sheet refetches the chosen period', (
      tester,
    ) async {
      final _Env env = await _pump(tester, page);

      await tester.tap(find.byKey(const Key('ledger-date-range')));
      await _settle(tester);
      expect(find.text('Date range'), findsWidgets);
      expect(find.text('Last 7 days'), findsOneWidget);
      expect(find.text('Custom range…'), findsOneWidget);

      await tester.tap(find.text('Last 7 days'));
      await _settle(tester);

      expect(find.text('Last 7 days'), findsNothing);
      expect(env.transactions.inputs, hasLength(2));
      final GetTransactionsInput input = env.transactions.inputs.last;
      expect(input.type, 'account');
      expect(input.accountId, 'acc-1');
      expect(
        input.endDate!.difference(input.startDate!),
        const Duration(days: 7),
      );
      expect(find.byType(TransactionSection), findsWidgets);
    });

    testWidgets('the edit action opens the account form', (tester) async {
      await _pump(tester, page);

      await tester.tap(find.byTooltip('Edit account'));
      await _settle(tester);

      expect(find.byType(AccountFormScreen), findsOneWidget);
      expect(find.text('Edit Account'), findsOneWidget);
      final route = ModalRoute.of(
        tester.element(find.byType(AccountFormScreen)),
      )!;
      expect((route as PageRoute).fullscreenDialog, isTrue);
    });

    testWidgets('shows an empty state for a period without transactions', (
      tester,
    ) async {
      await _pump(
        tester,
        page,
        configure: (_Env env) => env.transactions.transactionCount = 0,
      );

      expect(find.byType(PiggyEmptyState), findsOneWidget);
      expect(find.text('No transactions'), findsOneWidget);
      expect(find.byType(TransactionSection), findsNothing);
    });

    testWidgets('shows an error with a retry that refetches', (tester) async {
      final _Env env = await _pump(
        tester,
        page,
        configure: (_Env env) => env.transactions.failures = 1,
      );

      expect(find.byType(PiggyErrorState), findsOneWidget);
      await tester.tap(find.text('Retry'));
      await _settle(tester);

      expect(env.transactions.inputs, hasLength(2));
      expect(find.byType(PiggyErrorState), findsNothing);
      expect(find.byType(TransactionSection), findsWidgets);
    });

    testWidgets('pull-to-refresh refetches the account and transactions', (
      tester,
    ) async {
      final _Env env = await _pump(tester, page);

      await tester.fling(
        find.byType(CustomScrollView),
        const Offset(0, 400),
        1000,
      );
      await _settle(tester);

      expect(env.transactions.inputs, hasLength(2));
      expect(env.accounts.detailCalls, 2);
    });

    testWidgets('archived accounts have no add transaction action', (
      tester,
    ) async {
      await _pump(
        tester,
        (_Env env) => page(
          env,
          override: Account('acc-1', 'Old', 'Bank', r'$', 0, 'USD', true),
        ),
        configure: (_Env env) => env.accounts.archived = true,
      );

      expect(find.byTooltip('Add new transaction'), findsNothing);
      expect(find.textContaining('Archived'), findsOneWidget);
    });
  });

  group('category ledger', () {
    Widget page(_Env env) => CategoryDetailPage(
      category: category,
      transactionRepository: env.transactions,
    );

    testWidgets('shows the category header and transaction sections', (
      tester,
    ) async {
      final _Env env = await _pump(tester, page);

      expect(find.byType(LedgerScreen), findsOneWidget);
      expect(find.text('Groceries'), findsWidgets);
      expect(
        find.descendant(
          of: find.byType(CategoryLedgerHeader),
          matching: find.byType(Icon),
        ),
        findsOneWidget,
      );
      expect(find.text('Current balance'), findsNothing);
      expect(find.byType(TransactionSection), findsWidgets);
      expect(find.byTooltip('Add new transaction'), findsOneWidget);

      final GetTransactionsInput input = env.transactions.inputs.single;
      expect(input.type, 'category');
      expect(input.categoryId, 'cat-1');
      expect(input.accountId, isNull);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the date range sheet refetches the chosen period', (
      tester,
    ) async {
      final _Env env = await _pump(tester, page);

      await tester.tap(find.byKey(const Key('ledger-date-range')));
      await _settle(tester);
      await tester.tap(find.text('Last 90 days'));
      await _settle(tester);

      final GetTransactionsInput input = env.transactions.inputs.last;
      expect(input.type, 'category');
      expect(input.categoryId, 'cat-1');
      expect(
        input.endDate!.difference(input.startDate!),
        const Duration(days: 90),
      );
    });

    testWidgets('the edit action opens the category form', (tester) async {
      await _pump(tester, page);

      await tester.tap(find.byTooltip('Edit category'));
      await _settle(tester);

      expect(find.byType(CategoryFormPage), findsOneWidget);
      expect(find.text('Edit Category'), findsOneWidget);
      expect(
        find.byKey(const Key('category-icon-picker-control')),
        findsOneWidget,
      );
    });

    testWidgets('shows an empty state for a period without transactions', (
      tester,
    ) async {
      await _pump(
        tester,
        page,
        configure: (_Env env) => env.transactions.transactionCount = 0,
      );

      expect(find.text('No transactions'), findsOneWidget);
    });

    testWidgets('shows an error with a retry that refetches', (tester) async {
      final _Env env = await _pump(
        tester,
        page,
        configure: (_Env env) => env.transactions.failures = 1,
      );

      expect(find.byType(PiggyErrorState), findsOneWidget);
      await tester.tap(find.text('Retry'));
      await _settle(tester);

      expect(env.transactions.inputs, hasLength(2));
      expect(find.byType(TransactionSection), findsWidgets);
    });

    testWidgets('search filters the loaded transactions', (tester) async {
      await _pump(tester, page);

      await tester.enterText(
        find.descendant(
          of: find.byType(PiggySearchBar),
          matching: find.byType(EditableText),
        ),
        'Transaction 1',
      );
      await _settle(tester);
      expect(find.textContaining('1 transaction ·'), findsOneWidget);

      await tester.enterText(
        find.descendant(
          of: find.byType(PiggySearchBar),
          matching: find.byType(EditableText),
        ),
        'nothing matches',
      );
      await _settle(tester);
      expect(find.text('No matching transactions'), findsOneWidget);
    });
  });
}

Finder _amount(String text, PiggyAmountType type) => find.byWidgetPredicate(
  (Widget widget) =>
      widget is PiggyAmountText && widget.amount == text && widget.type == type,
);

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 20; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

class _Env {
  _Env(PiggyApiClient apiClient)
    : users = UserRepository(piggyApiClient: apiClient),
      transactions = _FakeTransactionRepository(apiClient),
      accounts = _FakeAccountRepository(apiClient),
      categories = _FakeCategoryRepository(apiClient);

  final UserRepository users;
  final _FakeTransactionRepository transactions;
  final _FakeAccountRepository accounts;
  final _FakeCategoryRepository categories;
}

Future<_Env> _pump(
  WidgetTester tester,
  Widget Function(_Env env) page, {
  void Function(_Env env)? configure,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final http.Client httpClient = http.Client();
  final _Env env = _Env(PiggyApiClient(httpClient: httpClient));
  configure?.call(env);

  // Never started: the ledger does not depend on the auth flow.
  final AuthBloc authBloc = AuthBloc(userRepository: env.users);
  final TransactionBloc transactionBloc = TransactionBloc(
    transactionRepository: env.transactions,
  );
  final TransactionDetailBloc transactionDetailBloc = TransactionDetailBloc(
    transactionRepository: env.transactions,
  );
  final AccountsBloc accountsBloc = AccountsBloc(
    accountRepository: env.accounts,
    transactionsBloc: transactionBloc,
    transactionDetailBloc: transactionDetailBloc,
    authBloc: authBloc,
  );
  final CategoriesBloc categoriesBloc = CategoriesBloc(
    categoryRepository: env.categories,
    authBloc: authBloc,
  );
  addTearDown(() async {
    await categoriesBloc.close();
    await accountsBloc.close();
    await transactionDetailBloc.close();
    await transactionBloc.close();
    await authBloc.close();
    httpClient.close();
  });

  await tester.pumpWidget(
    MultiRepositoryProvider(
      providers: [
        RepositoryProvider<TransactionRepository>.value(
          value: env.transactions,
        ),
        RepositoryProvider<AccountRepository>.value(value: env.accounts),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider<AuthBloc>.value(value: authBloc),
          BlocProvider<TransactionBloc>.value(value: transactionBloc),
          BlocProvider<TransactionDetailBloc>.value(
            value: transactionDetailBloc,
          ),
          BlocProvider<AccountsBloc>.value(value: accountsBloc),
          BlocProvider<CategoriesBloc>.value(value: categoriesBloc),
        ],
        child: MaterialApp(
          theme: PiggyTheme.light(),
          builder: (BuildContext context, Widget? child) =>
              PiggyDesignScope(child: child!),
          home: Builder(builder: (BuildContext context) => page(env)),
        ),
      ),
    ),
  );
  await _settle(tester);
  return env;
}

class _FakeTransactionRepository extends TransactionRepository {
  _FakeTransactionRepository(PiggyApiClient apiClient)
    : super(piggyApiClient: apiClient);

  int transactionCount = 3;
  int failures = 0;
  final List<GetTransactionsInput> inputs = <GetTransactionsInput>[];

  @override
  Future<TransactionsResult> getTransactions(GetTransactionsInput input) async {
    inputs.add(input);
    if (failures > 0) {
      failures--;
      throw Exception('transactions unavailable');
    }
    final DateTime now = DateTime.now();
    final List<Transaction> transactions = <Transaction>[
      for (var i = 0; i < transactionCount; i++)
        Transaction(
          id: 'tx-$i',
          description: 'Transaction $i',
          amount: -(i + 1).toDouble(),
          amountInDefaultCurrency: -(i + 1).toDouble(),
          balance: 100.0 - i,
          categoryName: 'Groceries',
          creatorUserName: 'Alex',
          accountName: 'Checking',
          accountCurrencySymbol: r'$',
          transactionTime: now
              .subtract(Duration(hours: i * 6))
              .toIso8601String(),
        ),
    ];
    return TransactionsResult(
      sections: groupTransactions(
        transactions: transactions,
        groupBy: input.groupBy,
      ),
      transactions: transactions,
    );
  }
}

class _FakeAccountRepository extends AccountRepository {
  _FakeAccountRepository(PiggyApiClient apiClient)
    : super(piggyApiClient: apiClient);

  int detailCalls = 0;
  bool archived = false;

  @override
  Future<Account> getAccountDetails(String accountId) async {
    detailCalls++;
    return Account(
      accountId,
      'Checking',
      'Bank',
      r'$',
      1234.5,
      'USD',
      archived,
    );
  }

  @override
  Future<TenantAccountsResult> getTenantAccounts() async =>
      TenantAccountsResult(userAccounts: const [], familyAccounts: const []);

  @override
  Future<List<Currency>> getCurrencies() async => <Currency>[
    Currency('US Dollar', 1, r'$', r'$', 'USD'),
  ];

  @override
  Future<List<AccountType>> getAccountTypes() async => const <AccountType>[];

  @override
  Future<AccountFormModel?> getAccountForEdit(String? id) async =>
      AccountFormModel(id: id, isArchived: false);
}

class _FakeCategoryRepository extends CategoryRepository {
  _FakeCategoryRepository(PiggyApiClient apiClient)
    : super(piggyApiClient: apiClient);

  @override
  Future<List<Category>> getTenantCategories() async => <Category>[
    Category(id: 'cat-1', name: 'Groceries'),
  ];
}
