import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:piggy_flutter/blocs/accounts/accounts.dart';
import 'package:piggy_flutter/blocs/auth/auth.dart';
import 'package:piggy_flutter/blocs/categories/categories.dart';
import 'package:piggy_flutter/blocs/theme_mode/theme_mode.dart';
import 'package:piggy_flutter/blocs/transaction/transaction.dart';
import 'package:piggy_flutter/blocs/transaction_detail/bloc.dart';
import 'package:piggy_flutter/design_system/design_system.dart';
import 'package:piggy_flutter/login/login.dart';
import 'package:piggy_flutter/models/models.dart';
import 'package:piggy_flutter/repositories/repositories.dart';
import 'package:piggy_flutter/screens/reports/categorywise_recent_months_report_screen.dart';
import 'package:piggy_flutter/screens/reports/reports_screen.dart';
import 'package:piggy_flutter/screens/settings/currency_settings_screen.dart';
import 'package:piggy_flutter/screens/settings/settings_screen.dart';
import 'package:piggy_flutter/screens/transaction/transaction_detail.dart';
import 'package:piggy_flutter/screens/transaction/transaction_form.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  group('Transaction detail', () {
    Transaction transaction({String creator = 'Alex'}) => Transaction(
      id: 'tx-1',
      description: 'Weekly groceries',
      amount: -12.5,
      amountInDefaultCurrency: -12.5,
      balance: 87.5,
      categoryName: 'Groceries',
      creatorUserName: creator,
      accountName: 'Checking',
      accountCurrencySymbol: r'$',
      transactionTime: DateTime(2026, 11, 30, 9, 15).toIso8601String(),
    );

    Future<_Env> pumpDetail(WidgetTester tester, Transaction tx) => _pump(
      tester,
      (BuildContext context) => Center(
        child: FilledButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              fullscreenDialog: true,
              builder: (_) => TransactionDetailPage(
                transaction: tx,
                transactionDetailBloc: context.read<TransactionDetailBloc>(),
              ),
            ),
          ),
          child: const Text('Open'),
        ),
      ),
      afterPump: (WidgetTester tester) async {
        await tester.tap(find.text('Open'));
        await _settle(tester);
      },
    );

    testWidgets('renders details and comments on cards at phone size', (
      tester,
    ) async {
      await pumpDetail(tester, transaction());

      expect(find.text('Transaction Details'), findsOneWidget);
      expect(_amount('-12.50 \$', PiggyAmountType.expense), findsOneWidget);
      expect(find.text('Weekly groceries'), findsOneWidget);
      expect(find.text('Checking'), findsOneWidget);
      expect(find.text('Comments'), findsOneWidget);
      expect(find.text('Looks right'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(PiggyCard),
          matching: find.byType(PiggyTextField),
        ),
        findsOneWidget,
      );
      expect(find.byType(PiggyCard), findsNWidgets(3));
      expect(tester.takeException(), isNull);
    });

    testWidgets('the owner deletes after confirming and the page closes', (
      tester,
    ) async {
      final _Env env = await pumpDetail(tester, transaction());

      expect(find.byTooltip('Edit transaction'), findsOneWidget);
      expect(find.byTooltip('Copy transaction'), findsOneWidget);
      await tester.tap(find.byTooltip('Delete transaction'));
      await _settle(tester);
      expect(find.text('Delete transaction?'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await _settle(tester);
      expect(env.transactions.deletedIds, isEmpty);

      await tester.tap(find.byTooltip('Delete transaction'));
      await _settle(tester);
      await tester.tap(find.text('Delete').last);
      await _settle(tester);

      expect(env.transactions.deletedIds, <String>['tx-1']);
      expect(find.byType(TransactionDetailPage), findsNothing);
    });

    testWidgets('other members see no edit or delete actions', (tester) async {
      await pumpDetail(tester, transaction(creator: 'Sam'));

      expect(find.byTooltip('Edit transaction'), findsNothing);
      expect(find.byTooltip('Copy transaction'), findsNothing);
      expect(find.byTooltip('Delete transaction'), findsNothing);
    });
  });

  group('Reports', () {
    testWidgets('reports home lists both reports', (tester) async {
      await _pump(tester, (_) => const ReportsScreen());

      expect(find.text('Monthly Categorywise'), findsOneWidget);
      expect(find.text('Categorywise Accounts'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    for (final Brightness brightness in Brightness.values) {
      testWidgets('recent months report charts render ($brightness)', (
        tester,
      ) async {
        await _pump(
          tester,
          (_) => const CategoryWiseRecentMonthsReportScreen(),
          brightness: brightness,
        );

        for (final Type chart in <Type>[PieChart, BarChart]) {
          expect(find.byType(chart), findsOneWidget);
          expect(
            find.ancestor(
              of: find.byType(chart),
              matching: find.byType(RepaintBoundary),
            ),
            findsWidgets,
          );
          expect(
            find.ancestor(
              of: find.byType(chart),
              matching: find.byType(PiggyCard),
            ),
            findsOneWidget,
          );
        }
        expect(find.text('This month by category'), findsOneWidget);
        // Legend: largest category first.
        expect(find.text('Rent'), findsWidgets);

        await tester.scrollUntilVisible(
          find.byType(DataTable),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.byType(DataTable), findsOneWidget);
        for (final String column in <String>[
          'Category',
          '3 Months Ago',
          'Last Month',
          'This Month',
        ]) {
          expect(
            find.descendant(
              of: find.byType(DataTable),
              matching: find.text(column),
            ),
            findsOneWidget,
          );
        }
        expect(
          find.descendant(
            of: find.byType(DataTable),
            matching: find.text('Fuel'),
          ),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('recent months report shows an error with retry', (
      tester,
    ) async {
      final _Env env = await _pump(
        tester,
        (_) => const CategoryWiseRecentMonthsReportScreen(),
        configure: (_Env env) => env.reports.failures = 1,
      );

      expect(find.byType(PiggyErrorState), findsOneWidget);
      await tester.tap(find.text('Retry'));
      await _settle(tester);
      expect(env.reports.calls, 2);
      expect(find.byType(PieChart), findsOneWidget);
    });
  });

  group('Settings', () {
    testWidgets('groups settings into sections and keeps the theme picker', (
      tester,
    ) async {
      final _Env env = await _pump(tester, (_) => const SettingsScreen());

      expect(find.text('General'), findsOneWidget);
      expect(find.text('Default Currency'), findsOneWidget);
      expect(find.text('USD'), findsOneWidget);
      expect(find.text('Notifications'), findsOneWidget);
      expect(find.text('Appearance'), findsOneWidget);
      expect(find.byType(PiggySection), findsNWidgets(2));
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Dark'));
      await _settle(tester);
      expect(env.themeMode.state, ThemeMode.dark);
    });

    testWidgets('currency settings marks and saves the default currency', (
      tester,
    ) async {
      final _Env env = await _pump(tester, (_) => const SettingsScreen());

      await tester.tap(find.text('Default Currency'));
      await _settle(tester);
      expect(find.byType(CurrencySettingsScreen), findsOneWidget);
      expect(find.text('US Dollar'), findsOneWidget);
      expect(
        find.descendant(
          of: find.ancestor(
            of: find.text('US Dollar'),
            matching: find.byType(ListTile),
          ),
          matching: find.byIcon(Icons.check),
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('Euro'));
      await _settle(tester);
      expect(find.byType(CurrencySettingsScreen), findsNothing);
      expect(env.users.changedCurrencies, <String>['EUR']);
    });
  });

  group('Login', () {
    testWidgets('renders the hero and inputs and signs in with trimmed '
        'values', (tester) async {
      final _Env env = await _pump(
        tester,
        (BuildContext context) => LoginPage(userRepository: _usersOf(context)),
      );

      expect(find.text('Piggy'), findsOneWidget);
      expect(find.byType(PiggyTextField), findsNWidgets(3));
      expect(find.byType(PiggyCard), findsOneWidget);
      expect(tester.takeException(), isNull);

      final Finder fields = find.descendant(
        of: find.byType(PiggyTextField),
        matching: find.byType(EditableText),
      );
      await tester.enterText(fields.at(0), ' family ');
      await tester.enterText(fields.at(1), ' alex ');
      await tester.enterText(fields.at(2), ' secret ');
      await tester.tap(find.text('Sign in'));
      await _settle(tester);

      expect(env.users.logins, <(String, String, String)>[
        ('family', 'alex', ' secret '),
      ]);
      expect(find.textContaining('Invalid credentials'), findsOneWidget);
    });
  });

  group('Transaction form', () {
    testWidgets('lays out without overflow at 200% text scale', (tester) async {
      await _pump(
        tester,
        (BuildContext context) => TransactionFormPage(
          transactionsBloc: context.read<TransactionBloc>(),
          description: 'Prefilled',
        ),
        textScale: 2,
      );

      expect(find.text('Add transaction'), findsOneWidget);
      expect(find.text('Prefilled'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Transfer'));
      await _settle(tester);
      await tester.scrollUntilVisible(
        find.text('To Account'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('To Account'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}

Finder _amount(String text, PiggyAmountType type) => find.byWidgetPredicate(
  (Widget widget) =>
      widget is PiggyAmountText && widget.amount == text && widget.type == type,
);

UserRepository _usersOf(BuildContext context) =>
    RepositoryProvider.of<UserRepository>(context);

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 20; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

class _Env {
  _Env(PiggyApiClient apiClient)
    : users = _FakeUserRepository(apiClient),
      transactions = _FakeTransactionRepository(apiClient),
      accounts = _FakeAccountRepository(apiClient),
      categories = _FakeCategoryRepository(apiClient),
      reports = _FakeReportRepository(apiClient);

  final _FakeUserRepository users;
  final _FakeTransactionRepository transactions;
  final _FakeAccountRepository accounts;
  final _FakeCategoryRepository categories;
  final _FakeReportRepository reports;
  late final ThemeModeCubit themeMode;
}

Future<_Env> _pump(
  WidgetTester tester,
  WidgetBuilder home, {
  Brightness brightness = Brightness.light,
  double textScale = 1,
  void Function(_Env env)? configure,
  Future<void> Function(WidgetTester tester)? afterPump,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  _mockOneSignalChannels(tester);

  final http.Client httpClient = http.Client();
  final _Env env = _Env(PiggyApiClient(httpClient: httpClient));
  configure?.call(env);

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
  env.themeMode = ThemeModeCubit();
  addTearDown(() async {
    await env.themeMode.close();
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
        RepositoryProvider<UserRepository>.value(value: env.users),
        RepositoryProvider<TransactionRepository>.value(
          value: env.transactions,
        ),
        RepositoryProvider<AccountRepository>.value(value: env.accounts),
        RepositoryProvider<ReportRepository>.value(value: env.reports),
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
          BlocProvider<ThemeModeCubit>.value(value: env.themeMode),
        ],
        child: MaterialApp(
          theme: brightness == Brightness.light
              ? PiggyTheme.light()
              : PiggyTheme.dark(),
          builder: (BuildContext context, Widget? child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: PiggyDesignScope(child: child!),
          ),
          home: Builder(builder: home),
        ),
      ),
    ),
  );
  await tester.pump();
  authBloc.add(AppStarted());
  await _settle(tester);
  await afterPump?.call(tester);
  return env;
}

/// AuthBloc talks to OneSignal on start; answer those platform calls so the
/// real auth flow can run (as in test/screens/tabs_test.dart).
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

class _FakeUserRepository extends UserRepository {
  _FakeUserRepository(PiggyApiClient apiClient)
    : super(piggyApiClient: apiClient);

  final List<(String, String, String)> logins = <(String, String, String)>[];
  final List<String> changedCurrencies = <String>[];
  String currency = 'USD';

  @override
  Future<bool> isFirstAccess() async => false;

  @override
  Future<bool> hasToken() async => true;

  @override
  Future<LoginInformationResult?> getCurrentLoginInformation() async =>
      LoginInformationResult(
        user: User(
          id: 1,
          name: 'Alex',
          surname: 'Doe',
          userName: 'Alex',
          emailAddress: 'alex@example.com',
        ),
        tenant: Tenant(id: 1, name: 'Family', tenancyName: 'family'),
      );

  @override
  Future<UserSettings> getUserSettings() async =>
      UserSettings(defaultCurrencyCode: currency);

  @override
  Future<void> changeDefaultCurrency(String currencyCode) async {
    changedCurrencies.add(currencyCode);
    currency = currencyCode;
  }

  @override
  Future<String?> authenticate({
    required String tenancyName,
    required String usernameOrEmailAddress,
    required String password,
  }) async {
    logins.add((tenancyName, usernameOrEmailAddress, password));
    throw Exception('Invalid credentials');
  }
}

class _FakeTransactionRepository extends TransactionRepository {
  _FakeTransactionRepository(PiggyApiClient apiClient)
    : super(piggyApiClient: apiClient);

  final List<String> deletedIds = <String>[];

  @override
  Future<void> deleteTransaction(String id) async => deletedIds.add(id);

  @override
  Future<List<TransactionComment>> getTransactionComments(String id) async =>
      <TransactionComment>[
        TransactionComment(
          id: 'c-1',
          content: 'Looks right',
          creatorUserName: 'Sam',
          creationTime: DateTime(2026, 11, 30, 10).toIso8601String(),
        ),
      ];
}

class _FakeAccountRepository extends AccountRepository {
  _FakeAccountRepository(PiggyApiClient apiClient)
    : super(piggyApiClient: apiClient);

  @override
  Future<TenantAccountsResult> getTenantAccounts() async =>
      TenantAccountsResult(
        userAccounts: <Account>[
          Account('acc-1', 'Checking', 'Bank', r'$', 100, 'USD', false),
          Account('acc-2', 'Savings', 'Bank', r'$', 500, 'USD', false),
        ],
        familyAccounts: const <Account>[],
      );

  @override
  Future<List<Currency>> getCurrencies() async => <Currency>[
    Currency('US Dollar', 1, r'$', r'$', 'USD'),
    Currency('Euro', 2, '€', '€', 'EUR'),
  ];
}

class _FakeCategoryRepository extends CategoryRepository {
  _FakeCategoryRepository(PiggyApiClient apiClient)
    : super(piggyApiClient: apiClient);

  @override
  Future<List<Category>> getTenantCategories() async => <Category>[
    Category(id: 'cat-1', name: 'Groceries'),
  ];
}

class _FakeReportRepository extends ReportRepository {
  _FakeReportRepository(PiggyApiClient apiClient)
    : super(piggyApiClient: apiClient);

  int calls = 0;
  int failures = 0;

  @override
  Future<List<CategoryWiseRecentMonthsReportItem>>
  getCategoryWiseTransactionSummaryHistory() async {
    calls++;
    if (failures > 0) {
      failures--;
      throw Exception('report unavailable');
    }
    CategoryWiseRecentMonthsReportItem item(String name, List<double> totals) =>
        CategoryWiseRecentMonthsReportItem(name, <Dataset>[
          for (final double total in totals) Dataset(total),
        ]);
    return <CategoryWiseRecentMonthsReportItem>[
      item('Groceries', <double>[-120, -140, -90]),
      item('Rent', <double>[-800, -800, -800]),
      item('Fuel', <double>[-40, 0, -60]),
    ];
  }
}
