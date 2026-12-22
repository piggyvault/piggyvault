import 'dart:async';

import 'package:flutter/foundation.dart' as foundation;
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:piggy_flutter/app/app.dart';
import 'package:piggy_flutter/app/app_shell.dart';
import 'package:piggy_flutter/app/deep_links.dart';
import 'package:piggy_flutter/app/router.dart';
import 'package:piggy_flutter/app/routes.dart';
import 'package:piggy_flutter/blocs/accounts/accounts.dart';
import 'package:piggy_flutter/blocs/auth/auth.dart';
import 'package:piggy_flutter/blocs/categories/categories.dart';
import 'package:piggy_flutter/blocs/recent_transactions/recent_transactions_bloc.dart';
import 'package:piggy_flutter/blocs/theme_mode/theme_mode.dart';
import 'package:piggy_flutter/blocs/transaction/transaction.dart';
import 'package:piggy_flutter/blocs/transaction_detail/bloc.dart';
import 'package:piggy_flutter/blocs/transaction_summary/transaction_summary_bloc.dart';
import 'package:piggy_flutter/design_system/design_system.dart';
import 'package:piggy_flutter/login/login.dart';
import 'package:piggy_flutter/models/models.dart';
import 'package:piggy_flutter/repositories/repositories.dart';
import 'package:piggy_flutter/screens/account/account_form.dart';
import 'package:piggy_flutter/screens/account/account_list.dart';
import 'package:piggy_flutter/screens/home/overview_screen.dart';
import 'package:piggy_flutter/screens/home/recent_transactions.dart';
import 'package:piggy_flutter/screens/home/side_bar_view.dart';
import 'package:piggy_flutter/screens/home/user_screen.dart';
import 'package:piggy_flutter/screens/category/category_list.dart';
import 'package:piggy_flutter/screens/intro_views/intro_views.dart';
import 'package:piggy_flutter/screens/reports/reports_screen.dart';
import 'package:piggy_flutter/screens/settings/settings_screen.dart';
import 'package:piggy_flutter/screens/transaction/transaction_detail.dart';
import 'package:piggy_flutter/screens/transaction/transaction_form.dart';
import 'package:piggy_flutter/splash/splash.dart';
import 'package:piggy_flutter/utils/adaptive_layout.dart';
import 'package:piggy_flutter/utils/common.dart';
import 'package:piggy_flutter/widgets/transaction_sections.dart';

void main() {
  group('authRedirect', () {
    test('bootstrapping states go to splash', () {
      expect(authRedirect(AuthUninitialized(), Routes.overview), Routes.splash);
      expect(authRedirect(AuthLoading(), Routes.login), Routes.splash);
      expect(authRedirect(AuthLoading(), Routes.splash), isNull);
    });

    test('first access goes to intro', () {
      expect(authRedirect(FirstAccess(), Routes.splash), Routes.intro);
      expect(authRedirect(FirstAccess(), Routes.overview), Routes.intro);
      expect(authRedirect(FirstAccess(), Routes.intro), isNull);
    });

    test('unauthenticated goes to login', () {
      expect(authRedirect(AuthUnauthenticated(), Routes.splash), Routes.login);
      expect(
        authRedirect(AuthUnauthenticated(), Routes.transactionDetail('t1')),
        Routes.login,
      );
      expect(authRedirect(AuthUnauthenticated(), Routes.login), isNull);
    });

    test('authenticated leaves splash/intro/login for overview only', () {
      final AuthState auth = _authenticated();
      expect(authRedirect(auth, Routes.splash), Routes.overview);
      expect(authRedirect(auth, Routes.intro), Routes.overview);
      expect(authRedirect(auth, Routes.login), Routes.overview);
      expect(authRedirect(auth, Routes.accounts), isNull);
      expect(authRedirect(auth, Routes.newTransaction), isNull);
      expect(authRedirect(auth, Routes.categoryDetail('c1')), isNull);
    });
  });

  group('Routes helpers', () {
    test('build id and query paths', () {
      expect(Routes.transactionDetail('t 1'), '/transactions/t%201');
      expect(Routes.accountDetail('a1'), '/accounts/a1');
      expect(Routes.categoryDetail('c1'), '/profile/categories/c1');
      expect(Routes.newTransactionWith(), Routes.newTransaction);
      expect(
        Routes.newTransactionWith(description: 'foo & bar'),
        '/transactions/new?description=foo+%26+bar',
      );
    });
  });

  test('AuthRefreshListenable notifies on auth changes and cancels on '
      'dispose', () async {
    final StreamController<AuthState> controller =
        StreamController<AuthState>.broadcast();
    final AuthRefreshListenable listenable = AuthRefreshListenable(
      controller.stream,
    );
    var notifications = 0;
    listenable.addListener(() => notifications++);

    controller.add(AuthUnauthenticated());
    await Future<void>.delayed(Duration.zero);
    expect(notifications, 1);
    expect(controller.hasListener, isTrue);

    listenable.dispose();
    expect(controller.hasListener, isFalse);
    await controller.close();
  });

  group('App router', () {
    testWidgets('unauthenticated users are redirected to /login', (
      tester,
    ) async {
      final harness = await _Harness.start(tester, hasToken: false);

      expect(harness.location, Routes.login);
      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.byType(AppShell), findsNothing);
      expect(harness.deepLinks.isAttached, isFalse);
    });

    testWidgets('first access is redirected to /intro', (tester) async {
      final harness = await _Harness.start(tester, firstAccess: true);

      expect(harness.location, Routes.intro);
      expect(find.byType(IntroViews), findsOneWidget);
      expect(harness.deepLinks.isAttached, isFalse);
    });

    testWidgets('app shows splash while auth is uninitialized', (tester) async {
      final harness = await _Harness.start(tester, startAuth: false);

      expect(harness.location, Routes.splash);
      expect(find.byType(SplashPage), findsOneWidget);
    });

    testWidgets('startup profile errors can be retried from the splash page', (
      tester,
    ) async {
      final harness = await _Harness.start(
        tester,
        failFirstProfileRequest: true,
      );

      expect(harness.location, Routes.splash);
      expect(find.text('Unable to load your profile.'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);

      await tester.tap(find.text('Retry'));
      await _settle(tester);

      expect(harness.location, Routes.overview);
      expect(harness.authBloc.state, isA<AuthAuthenticated>());
    });

    testWidgets('authenticated users land on /overview in the shell', (
      tester,
    ) async {
      final harness = await _Harness.start(tester);

      expect(harness.location, Routes.overview);
      expect(find.byType(AppShell), findsOneWidget);
      expect(find.byType(OverviewScreen), findsOneWidget);
      expect(find.byType(PiggyNavBar), findsOneWidget);
      expect(find.byType(PiggyAddButton), findsOneWidget);
      expect(find.byType(SideBarView), findsNothing);
      expect(harness.deepLinks.isAttached, isTrue);

      // Signed-in users can't navigate back to /login.
      harness.router.go(Routes.login);
      await _settle(tester);
      expect(harness.location, Routes.overview);

      // Logging out redirects to /login.
      harness.authBloc.add(LoggedOut());
      await _settle(tester);
      expect(harness.location, Routes.login);
      expect(find.byType(LoginPage), findsOneWidget);
    });

    testWidgets('tabs switch branches and retain their state', (tester) async {
      final harness = await _Harness.start(tester);

      await harness.tapTab('Transactions');
      expect(harness.location, Routes.transactions);
      expect(find.byType(RecentTransactionsPage), findsOneWidget);
      expect(_transactionRow(0), findsOneWidget);
      // The search query is branch-local UI state.
      await tester.enterText(_transactionSearchField(), 'Transaction 1');
      await _settle(tester);
      expect(harness.location, Routes.transactions);
      expect(_transactionRow(0), findsNothing);
      expect(_transactionRow(1), findsOneWidget);

      final State recentState = tester.state(
        find.byType(RecentTransactionsPage),
      );
      final ScrollableState scrollable = _transactionListScrollable(tester);
      expect(scrollable.position.maxScrollExtent, greaterThan(40));
      scrollable.position.jumpTo(40);
      await tester.pump();
      expect(scrollable.position.pixels, 40);

      await harness.tapTab('Accounts');
      expect(harness.location, Routes.accounts);
      expect(find.byType(AccountListPage), findsOneWidget);

      await harness.tapTab('Profile');
      expect(harness.location, Routes.profile);
      expect(find.byType(UserScreen), findsOneWidget);

      await harness.tapTab('Transactions');
      expect(harness.location, Routes.transactions);
      expect(
        tester.state(find.byType(RecentTransactionsPage)),
        same(recentState),
      );
      expect(_transactionListScrollable(tester).position.pixels, 40);
      // The query and its filter are still applied.
      expect(
        tester.widget<EditableText>(_transactionSearchField()).controller.text,
        'Transaction 1',
      );
      expect(_transactionRow(0), findsNothing);
      expect(_transactionRow(1), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(RecentTransactionsPage),
          matching: find.byType(TransactionSection),
        ),
        findsWidgets,
      );
    });

    testWidgets('add action opens the transaction form outside Accounts', (
      tester,
    ) async {
      final harness = await _Harness.start(tester);

      for (final String tab in <String>[
        'Overview',
        'Transactions',
        'Profile',
      ]) {
        await harness.tapTab(tab);
        expect(find.byTooltip('Add new account'), findsNothing);
        await tester.tap(find.byTooltip('Add new transaction'));
        await _settle(tester);

        expect(harness.location, Routes.newTransaction, reason: tab);
        expect(find.byType(TransactionFormPage), findsOneWidget);
        expect(find.byType(AccountFormScreen), findsNothing);
        final route = ModalRoute.of(
          tester.element(find.byType(TransactionFormPage)),
        )!;
        expect(route, isA<PageRoute<DismissDialogAction>>());
        expect((route as PageRoute).fullscreenDialog, isTrue);
        expect(route.transitionDuration, const Duration(milliseconds: 240));

        harness.router.pop();
        await _settle(tester);
        expect(find.byType(TransactionFormPage), findsNothing);
      }
    });

    testWidgets('add action opens the account form on Accounts', (
      tester,
    ) async {
      final harness = await _Harness.start(tester);

      await harness.tapTab('Accounts');
      expect(find.byTooltip('Add new transaction'), findsNothing);
      await tester.tap(find.byTooltip('Add new account'));
      await _settle(tester);

      expect(harness.location, Routes.newAccount);
      expect(find.byType(AccountFormScreen), findsOneWidget);
      expect(find.byType(TransactionFormPage), findsNothing);
      expect(find.text('Add Account'), findsOneWidget);

      harness.router.pop();
      await _settle(tester);
      expect(harness.location, Routes.accounts);
    });

    testWidgets('/transactions/new?description= prefills the form', (
      tester,
    ) async {
      final harness = await _Harness.start(tester);

      unawaited(
        harness.router.push(Routes.newTransactionWith(description: 'foo')),
      );
      await _settle(tester);

      expect(harness.location, '/transactions/new?description=foo');

      final TransactionFormPage form = tester.widget(
        find.byType(TransactionFormPage),
      );
      expect(form.description, 'foo');
      expect(
        find.descendant(
          of: find.byType(TransactionFormPage),
          matching: find.widgetWithText(TextFormField, 'foo'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('pending share intent opens a prefilled form after login', (
      tester,
    ) async {
      final harness = await _Harness.start(tester, sharedText: 'Shared lunch');

      expect(
        harness.location,
        Routes.newTransactionWith(description: 'Shared lunch'),
      );
      final TransactionFormPage form = tester.widget(
        find.byType(TransactionFormPage),
      );
      expect(form.description, 'Shared lunch');

      // The shell stays beneath the form.
      harness.router.pop();
      await _settle(tester);
      expect(harness.location, Routes.overview);
      expect(find.byType(OverviewScreen), findsOneWidget);
    });

    testWidgets('notification opens /transactions/:id resolved by id', (
      tester,
    ) async {
      final harness = await _Harness.start(tester);
      expect(harness.notificationHandler, isNotNull);

      harness.notificationHandler!(<String, dynamic>{
        'TransactionId': 'tx-3',
        'Description': 'Stale payload description',
        'Amount': '1.5',
        'TransactionTime': DateTime(2026, 12, 1).toIso8601String(),
      });
      await _settle(tester);

      expect(harness.location, Routes.transactionDetail('tx-3'));
      final TransactionDetailPage page = tester.widget(
        find.byType(TransactionDetailPage),
      );
      // Loaded state wins over the untrusted payload.
      expect(page.transaction!.id, 'tx-3');
      expect(page.transaction!.description, 'Transaction 3');
      final route = ModalRoute.of(
        tester.element(find.byType(TransactionDetailPage)),
      )!;
      expect((route as PageRoute).fullscreenDialog, isTrue);
    });

    testWidgets('notification falls back to payload when not loaded', (
      tester,
    ) async {
      final harness = await _Harness.start(tester);

      harness.notificationHandler!(<String, dynamic>{
        'TransactionId': 'remote-1',
        'Description': 'From notification',
        'Amount': '9.75',
        'TransactionTime': DateTime(2026, 12, 1).toIso8601String(),
        'CategoryName': 'Food',
        'CreatorUserName': 'Sam',
        'AccountName': 'Wallet',
      });
      await _settle(tester);

      expect(harness.location, Routes.transactionDetail('remote-1'));
      final TransactionDetailPage page = tester.widget(
        find.byType(TransactionDetailPage),
      );
      expect(page.transaction!.id, 'remote-1');
      expect(page.transaction!.description, 'From notification');
      expect(page.transaction!.amount, 9.75);
    });

    testWidgets('unknown transaction id shows a not-found page', (
      tester,
    ) async {
      final harness = await _Harness.start(tester);

      unawaited(harness.router.push(Routes.transactionDetail('missing')));
      await _settle(tester);

      expect(find.byType(TransactionDetailPage), findsNothing);
      expect(find.text('Not found'), findsOneWidget);
    });

    testWidgets('tapping a transaction row opens its detail route', (
      tester,
    ) async {
      final harness = await _Harness.start(tester);

      await harness.tapTab('Transactions');
      // The first row is on screen at the harness size; scrolling it into
      // view would park it under the pinned header.
      await tester.tap(_transactionRow(0));
      await _settle(tester);

      expect(harness.location, Routes.transactionDetail('tx-0'));
      final TransactionDetailPage page = tester.widget(
        find.byType(TransactionDetailPage),
      );
      expect(page.transaction!.id, 'tx-0');
      // Opened above the shell, not inside the branch navigator.
      expect(
        Navigator.of(tester.element(find.byType(TransactionDetailPage))),
        same(harness.rootNavigator),
      );
    });

    testWidgets('pushed forms return their DismissDialogAction result', (
      tester,
    ) async {
      final harness = await _Harness.start(tester);

      final Future<DismissDialogAction?> transactionResult = harness.router
          .push<DismissDialogAction>(Routes.newTransaction);
      await _settle(tester);
      Navigator.of(tester.element(find.byType(TransactionFormPage)))
          .pop(DismissDialogAction.save);
      await _settle(tester);
      expect(await transactionResult, DismissDialogAction.save);

      final Future<DismissDialogAction?> accountResult = harness.router
          .push<DismissDialogAction>(Routes.newAccount);
      await _settle(tester);
      Navigator.of(tester.element(find.byType(AccountFormScreen)))
          .pop(DismissDialogAction.discard);
      await _settle(tester);
      expect(await accountResult, DismissDialogAction.discard);
      expect(harness.location, Routes.overview);
    });

    testWidgets('account and category detail routes resolve from bloc state', (
      tester,
    ) async {
      // Default phone size: the shared ledger screen must not overflow.
      final harness = await _Harness.start(tester);

      unawaited(harness.router.push(Routes.accountDetail('acc-1')));
      await _settle(tester);
      expect(find.text('Checking'), findsWidgets);
      expect(harness.location, Routes.accountDetail('acc-1'));
      expect(tester.takeException(), isNull);
      harness.router.pop();
      await _settle(tester);

      unawaited(harness.router.push(Routes.categoryDetail('cat-1')));
      await _settle(tester);
      expect(harness.location, Routes.categoryDetail('cat-1'));
      expect(find.text('Groceries'), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('profile rows push categories, reports and settings', (
      tester,
    ) async {
      final harness = await _Harness.start(tester);
      await harness.tapTab('Profile');

      for (final (String title, String location, Type screen)
          in <(String, String, Type)>[
            ('Categories', Routes.categories, CategoryListPage),
            ('Reports', Routes.reports, ReportsScreen),
            ('Settings', Routes.settings, SettingsScreen),
          ]) {
        final Finder row = find.descendant(
          of: find.byType(ProfileNavigationRow),
          matching: find.text(title),
        );
        expect(row.hitTestable(), findsOneWidget, reason: title);
        await tester.tap(row);
        await _settle(tester);

        expect(harness.location, location);
        expect(find.byType(screen), findsOneWidget);
        expect(find.byType(Drawer), findsNothing);
        harness.router.pop();
        await _settle(tester);
        expect(harness.location, Routes.profile);
      }
    });

    testWidgets('profile log out confirms before signing out', (tester) async {
      final harness = await _Harness.start(tester);
      await harness.tapTab('Profile');

      await tester.tap(find.text('Log out'));
      await _settle(tester);
      expect(find.text('Log out?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await _settle(tester);
      expect(find.text('Log out?'), findsNothing);
      expect(harness.location, Routes.profile);
      expect(harness.authBloc.state, isA<AuthAuthenticated>());

      await tester.tap(find.text('Log out'));
      await _settle(tester);
      // The dialog's confirm button is painted above the row.
      await tester.tap(find.text('Log out').last);
      await _settle(tester);
      expect(harness.authBloc.state, isA<AuthUnauthenticated>());
      expect(harness.location, Routes.login);
    });

    testWidgets('side strip mode uses the floating side bar', (tester) async {
      final harness = await _Harness.start(
        tester,
        size: const Size(900, 1200),
        rightInset: 84,
      );

      expect(find.byType(AppShell), findsOneWidget);
      expect(find.byType(SideStripPortal), findsOneWidget);
      expect(find.byType(SideBarView), findsOneWidget);
      expect(find.byType(PiggyNavBar), findsNothing);
      expect(tester.takeException(), isNull);

      await tester.tap(find.byTooltip('Accounts'));
      await _settle(tester);
      expect(harness.location, Routes.accounts);

      await tester.tap(find.byTooltip('Add new account'));
      await _settle(tester);
      expect(find.byType(AccountFormScreen), findsOneWidget);
      expect(
        tester
            .getSize(
              find.descendant(
                of: find.byType(AccountFormScreen),
                matching: find.byType(ListView),
              ),
            )
            .width,
        816,
      );
    });

    testWidgets('compact side strip transaction form fills the safe pane', (
      tester,
    ) async {
      foundation.debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      addTearDown(() => foundation.debugDefaultTargetPlatformOverride = null);
      const MethodChannel reservedRegions = MethodChannel(
        'liquid_glass_widgets/reserved_regions',
      );
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        reservedRegions,
        (call) async => switch (call.method) {
          'observe' => const <Object?>[],
          'verticalBarEdge' => 'trailing',
          _ => null,
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          reservedRegions,
          null,
        ),
      );

      final harness = await _Harness.start(
        tester,
        size: const Size(466, 678),
        rightInset: 84,
        wrapGlass: true,
      );

      await tester.tap(find.byTooltip('Add new transaction'));
      await _settle(tester);

      expect(harness.location, Routes.newTransaction);
      final Finder form = find.byType(TransactionFormPage);
      expect(form, findsOneWidget);
      expect(
        tester
            .getSize(find.descendant(of: form, matching: find.byType(ListView)))
            .width,
        382,
      );
      expect(
        tester
            .getSize(
              find.descendant(of: form, matching: find.byType(PiggyCard)).first,
            )
            .width,
        350,
      );
    });

    testWidgets('narrow side strip lays the side bar beside the content', (
      tester,
    ) async {
      final harness = await _Harness.start(
        tester,
        size: const Size(1100, 480),
        leftInset: 40,
      );

      final BuildContext shellContext = tester.element(find.byType(AppShell));
      final VerticalControlsSide? side = AdaptiveLayout.verticalControlsSide(
        shellContext,
      );
      expect(side, isNotNull);
      expect(
        AdaptiveLayout.sideStripWidth(shellContext, side!),
        lessThan(AdaptiveLayout.minSideStripWidth),
      );
      expect(find.byType(SideStripPortal), findsNothing);
      expect(find.byType(SideBarView), findsOneWidget);
      expect(find.byType(PiggyNavBar), findsNothing);

      await tester.tap(find.byTooltip('Transactions'));
      await _settle(tester);
      expect(harness.location, Routes.transactions);
      expect(tester.takeException(), isNull);
    });
  });
}

AuthAuthenticated _authenticated() => AuthAuthenticated(
  user: User(
    id: 1,
    name: 'Alex',
    surname: 'Doe',
    emailAddress: 'alex@example.com',
  ),
  tenant: Tenant(id: 1, name: 'Family', tenancyName: 'family'),
);

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 20; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Rows show the description in their subtitle, followed by the owner and
/// account (see `TransactionListTile`).
Finder _transactionRow(int index) =>
    find.text("Transaction $index\nAlex's Checking");

Finder _transactionSearchField() => find.descendant(
  of: find.byType(PiggySearchBar),
  matching: find.byType(EditableText),
);

/// The tab's own scroll view (it hosts the search bar and the sections).
ScrollableState _transactionListScrollable(WidgetTester tester) =>
    tester.state<ScrollableState>(
      find
          .descendant(
            of: find.byType(RecentTransactionsPage),
            matching: find.byType(Scrollable),
          )
          .first,
    );

class _Harness {
  _Harness._(this.tester, this.deepLinks);

  final WidgetTester tester;
  final DeepLinks deepLinks;
  late final AuthBloc authBloc;
  void Function(Map<String, dynamic>? payload)? notificationHandler;

  static Future<_Harness> start(
    WidgetTester tester, {
    bool firstAccess = false,
    bool hasToken = true,
    bool failFirstProfileRequest = false,
    bool startAuth = true,
    String? sharedText,
    // A portrait phone; the compact (bottom bar) shell layout.
    Size size = const Size(390, 844),
    double rightInset = 0,
    double leftInset = 0,
    bool wrapGlass = false,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.view.padding = FakeViewPadding(left: leftInset, right: rightInset);
    tester.view.viewPadding = FakeViewPadding(
      left: leftInset,
      right: rightInset,
    );
    addTearDown(tester.view.reset);
    _mockOneSignalChannels(tester);

    final http.Client httpClient = http.Client();
    final PiggyApiClient apiClient = PiggyApiClient(httpClient: httpClient);
    final userRepository = _FakeUserRepository(
      apiClient,
      firstAccess: firstAccess,
      tokenPresent: hasToken,
      failFirstProfileRequest: failFirstProfileRequest,
    );
    final transactionRepository = _FakeTransactionRepository(apiClient);
    final accountRepository = _FakeAccountRepository(apiClient);
    final categoryRepository = _FakeCategoryRepository(apiClient);
    final reportRepository = ReportRepository(piggyApiClient: apiClient);

    late final _Harness harness;
    final DeepLinks deepLinks = DeepLinks(
      registerNotificationListener: (handler) =>
          harness.notificationHandler = handler,
      readSharedText: () async => sharedText,
    );
    harness = _Harness._(tester, deepLinks);

    final themeModeCubit = ThemeModeCubit();
    final authBloc = AuthBloc(userRepository: userRepository);
    harness.authBloc = authBloc;
    final transactionBloc = TransactionBloc(
      transactionRepository: transactionRepository,
    );
    final transactionDetailBloc = TransactionDetailBloc(
      transactionRepository: transactionRepository,
    );
    final categoriesBloc = CategoriesBloc(
      categoryRepository: categoryRepository,
      authBloc: authBloc,
    );
    final accountsBloc = AccountsBloc(
      accountRepository: accountRepository,
      transactionsBloc: transactionBloc,
      transactionDetailBloc: transactionDetailBloc,
      authBloc: authBloc,
    );
    final recentTransactionsBloc = RecentTransactionsBloc(
      transactionDetailBloc: transactionDetailBloc,
      transactionRepository: transactionRepository,
      transactionsBloc: transactionBloc,
      authBloc: authBloc,
    );
    final transactionSummaryBloc = TransactionSummaryBloc(
      transactionDetailBloc: transactionDetailBloc,
      transactionsBloc: transactionBloc,
      authBloc: authBloc,
      transactionRepository: transactionRepository,
    );

    addTearDown(() async {
      await transactionSummaryBloc.close();
      await recentTransactionsBloc.close();
      await accountsBloc.close();
      await categoriesBloc.close();
      await transactionDetailBloc.close();
      await transactionBloc.close();
      await authBloc.close();
      await themeModeCubit.close();
      httpClient.close();
    });

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<ThemeModeCubit>.value(value: themeModeCubit),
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
        child: wrapGlass
            ? PiggyGlassSetup.wrap(
                child: App(
                  userRepository: userRepository,
                  transactionRepository: transactionRepository,
                  accountRepository: accountRepository,
                  reportRepository: reportRepository,
                  deepLinks: deepLinks,
                ),
              )
            : App(
                userRepository: userRepository,
                transactionRepository: transactionRepository,
                accountRepository: accountRepository,
                reportRepository: reportRepository,
                deepLinks: deepLinks,
              ),
      ),
    );
    await _settle(tester);

    if (startAuth) {
      authBloc.add(AppStarted());
      await _settle(tester);
      expect(authBloc.state, isNot(isA<AuthUninitialized>()));
      expect(authBloc.state, isNot(isA<AuthLoading>()));
    }
    return harness;
  }

  GoRouter get router =>
      GoRouter.of(tester.element(find.byType(Navigator).first));

  NavigatorState get rootNavigator =>
      tester.state<NavigatorState>(find.byType(Navigator).first);

  /// Location of the top-most (possibly pushed) route.
  String get location => router.state.uri.toString();

  Future<void> tapTab(String label) async {
    await tester.tap(
      // The glass bar paints each label in two layers (normal + selected tint).
      find
          .descendant(of: find.byType(PiggyNavBar), matching: find.text(label))
          .hitTestable()
          .first,
    );
    await _settle(tester);
  }
}

/// AuthBloc talks to OneSignal on start/logout; answer those platform calls
/// so the real auth flow can run in widget tests.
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
  final messenger = tester.binding.defaultBinaryMessenger;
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
  _FakeUserRepository(
    PiggyApiClient apiClient, {
    required this.firstAccess,
    required this.tokenPresent,
    this.failFirstProfileRequest = false,
  }) : super(piggyApiClient: apiClient);

  final bool firstAccess;
  final bool failFirstProfileRequest;
  bool tokenPresent;
  bool _hasFailedProfileRequest = false;

  @override
  Future<bool> isFirstAccess() async => firstAccess;

  @override
  Future<bool> hasToken() async => tokenPresent;

  @override
  Future<void> deleteToken() async => tokenPresent = false;

  @override
  Future<LoginInformationResult?> getCurrentLoginInformation() async {
    if (failFirstProfileRequest && !_hasFailedProfileRequest) {
      _hasFailedProfileRequest = true;
      throw Exception('Temporary network failure');
    }
    final AuthAuthenticated auth = _authenticated();
    return LoginInformationResult(user: auth.user, tenant: auth.tenant);
  }

  @override
  Future<UserSettings> getUserSettings() async =>
      UserSettings(defaultCurrencyCode: 'USD');
}

class _FakeTransactionRepository extends TransactionRepository {
  _FakeTransactionRepository(PiggyApiClient apiClient)
    : super(piggyApiClient: apiClient);

  @override
  Future<TransactionsResult> getTransactions(GetTransactionsInput input) async {
    final DateTime now = DateTime.now();
    final List<Transaction> transactions = <Transaction>[
      for (var i = 0; i < 30; i++)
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

  @override
  Future<TransactionSummary> getTransactionSummary(String duration) async =>
      TransactionSummary(0, 0, 0, 0, 0, 0, 0, 0, '0%', r'$', 0);

  @override
  Future<List<TransactionComment>> getTransactionComments(String id) async =>
      const <TransactionComment>[];
}

class _FakeAccountRepository extends AccountRepository {
  _FakeAccountRepository(PiggyApiClient apiClient)
    : super(piggyApiClient: apiClient);

  @override
  Future<TenantAccountsResult> getTenantAccounts() async =>
      TenantAccountsResult(
        userAccounts: <Account>[
          Account('acc-1', 'Checking', 'Bank', r'$', 100, 'USD', false),
        ],
        familyAccounts: const <Account>[],
      );
}

class _FakeCategoryRepository extends CategoryRepository {
  _FakeCategoryRepository(PiggyApiClient apiClient)
    : super(piggyApiClient: apiClient);

  @override
  Future<List<Category>> getTenantCategories() async => <Category>[
    Category(id: 'cat-1', name: 'Groceries'),
  ];
}
