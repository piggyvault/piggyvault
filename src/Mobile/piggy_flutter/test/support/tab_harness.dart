import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:piggy_flutter/blocs/accounts/accounts.dart';
import 'package:piggy_flutter/blocs/auth/auth.dart';
import 'package:piggy_flutter/blocs/categories/categories.dart';
import 'package:piggy_flutter/blocs/recent_transactions/recent_transactions_bloc.dart';
import 'package:piggy_flutter/blocs/transaction/transaction.dart';
import 'package:piggy_flutter/blocs/transaction_detail/bloc.dart';
import 'package:piggy_flutter/blocs/transaction_summary/transaction_summary_bloc.dart';
import 'package:piggy_flutter/design_system/design_system.dart';
import 'package:piggy_flutter/models/models.dart';
import 'package:piggy_flutter/repositories/repositories.dart';
import 'package:piggy_flutter/utils/adaptive_layout.dart';

// Shared harness for the primary tabs: fake repositories, the real blocs and
// a themed MaterialApp (used by tabs_test.dart and accessibility_test.dart).

const int tabTransactionCount = 12;

Future<void> settleTab(WidgetTester tester) async {
  for (var i = 0; i < 20; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

class TabEnv {
  TabEnv(PiggyApiClient apiClient)
    : users = FakeUserRepository(apiClient),
      transactions = FakeTransactionRepository(apiClient),
      accounts = FakeAccountRepository(apiClient),
      categories = FakeCategoryRepository(apiClient);

  final FakeUserRepository users;
  final FakeTransactionRepository transactions;
  final FakeAccountRepository accounts;
  final FakeCategoryRepository categories;
}

Future<TabEnv> pumpTab(
  WidgetTester tester,
  Widget tab, {
  Size size = const Size(390, 844),
  double textScale = 1,
  bool disableAnimations = false,
  bool startAuth = true,
  Brightness brightness = Brightness.light,
  void Function(TabEnv env)? configure,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  _mockOneSignalChannels(tester);

  final http.Client httpClient = http.Client();
  final TabEnv env = TabEnv(PiggyApiClient(httpClient: httpClient));
  configure?.call(env);

  final AuthBloc authBloc = AuthBloc(userRepository: env.users);
  final TransactionBloc transactionBloc = TransactionBloc(
    transactionRepository: env.transactions,
  );
  final TransactionDetailBloc transactionDetailBloc = TransactionDetailBloc(
    transactionRepository: env.transactions,
  );
  final CategoriesBloc categoriesBloc = CategoriesBloc(
    categoryRepository: env.categories,
    authBloc: authBloc,
  );
  final AccountsBloc accountsBloc = AccountsBloc(
    accountRepository: env.accounts,
    transactionsBloc: transactionBloc,
    transactionDetailBloc: transactionDetailBloc,
    authBloc: authBloc,
  );
  final RecentTransactionsBloc recentTransactionsBloc = RecentTransactionsBloc(
    transactionDetailBloc: transactionDetailBloc,
    transactionRepository: env.transactions,
    transactionsBloc: transactionBloc,
    authBloc: authBloc,
  );
  final TransactionSummaryBloc transactionSummaryBloc = TransactionSummaryBloc(
    transactionDetailBloc: transactionDetailBloc,
    transactionsBloc: transactionBloc,
    authBloc: authBloc,
    transactionRepository: env.transactions,
  );
  addTearDown(() async {
    for (final Completer<void>? gate in <Completer<void>?>[
      env.transactions.gate,
      env.accounts.gate,
    ]) {
      if (gate != null && !gate.isCompleted) {
        gate.complete();
      }
    }
    await transactionSummaryBloc.close();
    await recentTransactionsBloc.close();
    await accountsBloc.close();
    await categoriesBloc.close();
    await transactionDetailBloc.close();
    await transactionBloc.close();
    await authBloc.close();
    httpClient.close();
  });

  await tester.pumpWidget(
    MultiRepositoryProvider(
      providers: [
        RepositoryProvider<UserRepository>.value(value: env.users),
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
          BlocProvider<CategoriesBloc>.value(value: categoriesBloc),
          BlocProvider<AccountsBloc>.value(value: accountsBloc),
          BlocProvider<RecentTransactionsBloc>.value(
            value: recentTransactionsBloc,
          ),
          BlocProvider<TransactionSummaryBloc>.value(
            value: transactionSummaryBloc,
          ),
        ],
        child: MaterialApp(
          theme: brightness == Brightness.dark
              ? PiggyTheme.dark()
              : PiggyTheme.light(),
          builder: (BuildContext context, Widget? child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(textScale),
              disableAnimations: disableAnimations,
            ),
            child: PiggyDesignScope(child: child!),
          ),
          home: BottomBarInset(height: 82, child: tab),
        ),
      ),
    ),
  );
  await tester.pump();

  if (startAuth) {
    authBloc.add(AppStarted());
  }
  await settleTab(tester);
  return env;
}

/// AuthBloc talks to OneSignal on start; answer those platform calls so the
/// real auth flow can run (as in test/app/router_test.dart).
void _mockOneSignalChannels(WidgetTester tester) {
  const List<String> channels = <String>[
    'OneSignal',
    'OneSignal#pushsubscription',
    'OneSignal#user',
    'OneSignal#notifications',
    'OneSignal#liveactivities',
    'OneSignal#debug',
    'OneSignal#location',
    'OneSignal#inappmessages',
    'OneSignal#session',
  ];
  final TestDefaultBinaryMessenger messenger =
      tester.binding.defaultBinaryMessenger;
  for (final String name in channels) {
    final MethodChannel channel = MethodChannel(name);
    messenger.setMockMethodCallHandler(
      channel,
      (MethodCall call) async =>
          call.method.contains('Permission') ? true : null,
    );
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
  }
}

AuthAuthenticated tabAuthenticated() => AuthAuthenticated(
  user: User(
    id: 1,
    name: 'Alex',
    surname: 'Doe',
    userName: 'Alex',
    emailAddress: 'alex@example.com',
  ),
  tenant: Tenant(id: 1, name: 'Family', tenancyName: 'family'),
);

class FakeUserRepository extends UserRepository {
  FakeUserRepository(PiggyApiClient apiClient)
    : super(piggyApiClient: apiClient);

  bool tokenPresent = true;
  int settingsFailures = 0;
  int settingsCalls = 0;

  @override
  Future<bool> isFirstAccess() async => false;

  @override
  Future<bool> hasToken() async => tokenPresent;

  @override
  Future<void> deleteToken() async => tokenPresent = false;

  @override
  Future<LoginInformationResult?> getCurrentLoginInformation() async {
    final AuthAuthenticated auth = tabAuthenticated();
    return LoginInformationResult(user: auth.user, tenant: auth.tenant);
  }

  @override
  Future<UserSettings> getUserSettings() async {
    settingsCalls++;
    if (settingsFailures > 0) {
      settingsFailures--;
      throw Exception('settings unavailable');
    }
    return UserSettings(defaultCurrencyCode: 'USD');
  }
}

class FakeTransactionRepository extends TransactionRepository {
  FakeTransactionRepository(PiggyApiClient apiClient)
    : super(piggyApiClient: apiClient);

  /// While set, list and summary requests wait for it to complete.
  Completer<void>? gate;
  int transactionCount = tabTransactionCount;
  String creator = 'Alex';
  int transactionFailures = 0;
  int transactionCalls = 0;
  int summaryFailures = 0;
  int summaryCalls = 0;
  final List<String> deletedIds = <String>[];
  TransactionSummary summary = TransactionSummary(
    5000,
    2500,
    2400,
    1200,
    300,
    900,
    1500,
    900,
    '50%',
    r'$',
    tabTransactionCount,
  );

  @override
  Future<TransactionsResult> getTransactions(GetTransactionsInput input) async {
    transactionCalls++;
    await gate?.future;
    if (transactionFailures > 0) {
      transactionFailures--;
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
          creatorUserName: creator,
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

  @override
  Future<TransactionSummary> getTransactionSummary(String duration) async {
    summaryCalls++;
    await gate?.future;
    if (summaryFailures > 0) {
      summaryFailures--;
      throw Exception('summary unavailable');
    }
    return summary;
  }

  @override
  Future<void> deleteTransaction(String id) async => deletedIds.add(id);

  @override
  Future<List<TransactionComment>> getTransactionComments(String id) async =>
      const <TransactionComment>[];
}

class FakeAccountRepository extends AccountRepository {
  FakeAccountRepository(PiggyApiClient apiClient)
    : super(piggyApiClient: apiClient);

  Completer<void>? gate;
  bool empty = false;
  int failures = 0;
  int calls = 0;

  @override
  Future<TenantAccountsResult> getTenantAccounts() async {
    calls++;
    await gate?.future;
    if (failures > 0) {
      failures--;
      throw Exception('accounts unavailable');
    }
    if (empty) {
      return TenantAccountsResult(
        userAccounts: const <Account>[],
        familyAccounts: const <Account>[],
      );
    }
    return TenantAccountsResult(
      userAccounts: <Account>[
        Account('acc-1', 'Checking', 'Bank', r'$', 100, 'USD', false),
      ],
      familyAccounts: <Account>[
        Account('acc-2', 'Card', 'Credit card', r'$', -25, 'USD', false),
      ],
    );
  }
}

class FakeCategoryRepository extends CategoryRepository {
  FakeCategoryRepository(PiggyApiClient apiClient)
    : super(piggyApiClient: apiClient);

  @override
  Future<List<Category>> getTenantCategories() async => <Category>[
    Category(id: 'cat-1', name: 'Groceries'),
  ];
}
