import 'dart:async';

import 'package:flutter/foundation.dart' hide Category;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:piggy_flutter/app/app_shell.dart';
import 'package:piggy_flutter/app/routes.dart';
import 'package:piggy_flutter/blocs/accounts/accounts.dart';
import 'package:piggy_flutter/blocs/auth/auth.dart';
import 'package:piggy_flutter/blocs/categories/categories.dart';
import 'package:piggy_flutter/blocs/recent_transactions/recent_transactions_bloc.dart';
import 'package:piggy_flutter/blocs/recent_transactions/recent_transactions_state.dart';
import 'package:piggy_flutter/blocs/transaction/transaction.dart';
import 'package:piggy_flutter/blocs/transaction_detail/bloc.dart';
import 'package:piggy_flutter/design_system/design_system.dart';
import 'package:piggy_flutter/design_system/gallery/component_gallery.dart';
import 'package:piggy_flutter/login/login.dart';
import 'package:piggy_flutter/models/models.dart';
import 'package:piggy_flutter/repositories/repositories.dart';
import 'package:piggy_flutter/screens/account/account_detail.dart';
import 'package:piggy_flutter/screens/account/account_form.dart';
import 'package:piggy_flutter/screens/account/account_list.dart';
import 'package:piggy_flutter/screens/category/category_detail.dart';
import 'package:piggy_flutter/screens/category/category_list.dart';
import 'package:piggy_flutter/screens/home/overview_screen.dart';
import 'package:piggy_flutter/screens/home/recent_transactions.dart';
import 'package:piggy_flutter/screens/home/user_screen.dart';
import 'package:piggy_flutter/screens/intro_views/intro_views.dart';
import 'package:piggy_flutter/screens/reports/reports_screen.dart';
import 'package:piggy_flutter/screens/settings/settings_screen.dart';
import 'package:piggy_flutter/screens/transaction/transaction_detail.dart';
import 'package:piggy_flutter/screens/transaction/transaction_form.dart';
import 'package:piggy_flutter/splash/splash.dart';
import 'package:piggy_flutter/utils/common.dart';

/// `extra` for [Routes.transaction] carrying untrusted data (e.g. a push
/// notification payload) that is only used when the transaction can't be
/// resolved by id from loaded state.
@immutable
class TransactionFallback {
  const TransactionFallback(this.transaction);

  final Transaction transaction;
}

/// Re-runs router redirects whenever [AuthBloc] emits a new state.
class AuthRefreshListenable extends ChangeNotifier {
  AuthRefreshListenable(Stream<AuthState> stream) {
    _subscription = stream.listen((AuthState _) => notifyListeners());
  }

  late final StreamSubscription<AuthState> _subscription;

  @override
  void dispose() {
    unawaited(_subscription.cancel());
    super.dispose();
  }
}

/// Maps the current [auth] state and [location] to a redirect target, or null
/// to stay on [location].
String? authRedirect(AuthState auth, String location) {
  if (kDebugMode && location == ComponentGallery.routeName) {
    return null;
  }
  if (auth is AuthAuthenticated) {
    return Routes.unauthenticatedPaths.contains(location)
        ? Routes.overview
        : null;
  }
  if (auth is FirstAccess) {
    return location == Routes.intro ? null : Routes.intro;
  }
  if (auth is AuthUnauthenticated) {
    return location == Routes.login ? null : Routes.login;
  }
  // AuthUninitialized / AuthLoading / AuthError.
  return location == Routes.splash ? null : Routes.splash;
}

/// Builds the app [GoRouter].
///
/// [refreshListenable] is typically an [AuthRefreshListenable] over
/// [authBloc]'s stream; the caller owns and disposes it.
GoRouter createAppRouter({
  required AuthBloc authBloc,
  required Listenable refreshListenable,
  GlobalKey<NavigatorState>? navigatorKey,
  String initialLocation = Routes.splash,
}) {
  final GlobalKey<NavigatorState> rootNavigatorKey =
      navigatorKey ?? GlobalKey<NavigatorState>(debugLabel: 'root');

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: initialLocation,
    refreshListenable: refreshListenable,
    redirect: (BuildContext context, GoRouterState state) =>
        authRedirect(authBloc.state, state.matchedLocation),
    routes: <RouteBase>[
      GoRoute(
        path: Routes.splash,
        builder: (BuildContext context, GoRouterState state) =>
            const SplashPage(),
      ),
      GoRoute(
        path: Routes.intro,
        builder: (BuildContext context, GoRouterState state) =>
            const IntroViews(),
      ),
      GoRoute(
        path: Routes.login,
        builder: (BuildContext context, GoRouterState state) => LoginPage(
          userRepository: RepositoryProvider.of<UserRepository>(context),
        ),
      ),
      StatefulShellRoute.indexedStack(
        builder: (
          BuildContext context,
          GoRouterState state,
          StatefulNavigationShell navigationShell,
        ) => AppShell(navigationShell: navigationShell),
        branches: <StatefulShellBranch>[
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: Routes.overview,
                builder: (BuildContext context, GoRouterState state) =>
                    const OverviewScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: Routes.transactions,
                builder: (BuildContext context, GoRouterState state) =>
                    const RecentTransactionsPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: Routes.accounts,
                builder: (BuildContext context, GoRouterState state) =>
                    const AccountListPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: Routes.profile,
                builder: (BuildContext context, GoRouterState state) =>
                    const UserScreen(),
              ),
            ],
          ),
        ],
      ),
      // Full-screen routes presented above the shell on the root navigator.
      // `new` must be declared before `:id`.
      GoRoute(
        path: Routes.newTransaction,
        pageBuilder: (BuildContext context, GoRouterState state) =>
            TransactionFormRoutePage<DismissDialogAction>(
              key: state.pageKey,
              name: state.name,
              child: TransactionFormPage(
                transactionsBloc: BlocProvider.of<TransactionBloc>(context),
                description: state.uri.queryParameters[Routes.descriptionParam],
              ),
            ),
      ),
      GoRoute(
        path: Routes.transaction,
        pageBuilder: (BuildContext context, GoRouterState state) =>
            MaterialPage<void>(
              key: state.pageKey,
              fullscreenDialog: true,
              child: _transactionDetail(context, state),
            ),
      ),
      GoRoute(
        path: Routes.newAccount,
        pageBuilder: (BuildContext context, GoRouterState state) =>
            MaterialPage<DismissDialogAction>(
              key: state.pageKey,
              child: const AccountFormScreen(title: 'Add Account'),
            ),
      ),
      GoRoute(
        path: Routes.account,
        builder: (BuildContext context, GoRouterState state) =>
            _accountDetail(context, state),
      ),
      GoRoute(
        path: Routes.categories,
        builder: (BuildContext context, GoRouterState state) =>
            const CategoryListPage(),
      ),
      GoRoute(
        path: Routes.category,
        pageBuilder: (BuildContext context, GoRouterState state) =>
            MaterialPage<void>(
              key: state.pageKey,
              fullscreenDialog: true,
              child: _categoryDetail(context, state),
            ),
      ),
      GoRoute(
        path: Routes.reports,
        builder: (BuildContext context, GoRouterState state) =>
            const ReportsScreen(),
      ),
      GoRoute(
        path: Routes.settings,
        builder: (BuildContext context, GoRouterState state) =>
            const SettingsScreen(),
      ),
      if (kDebugMode)
        GoRoute(
          path: ComponentGallery.routeName,
          builder: (BuildContext context, GoRouterState state) =>
              const ComponentGallery(),
        ),
    ],
  );
}

Widget _transactionDetail(BuildContext context, GoRouterState state) {
  final String id = state.pathParameters['id']!;
  final Object? extra = state.extra;

  // A full object from a list tap is used as-is.
  Transaction? transaction = extra is Transaction && extra.id == id
      ? extra
      : null;
  if (transaction == null) {
    final RecentTransactionsState recent =
        BlocProvider.of<RecentTransactionsBloc>(context).state;
    if (recent is RecentTransactionsLoaded) {
      transaction = recent.allTransactions.transactions
          .where((Transaction t) => t.id == id)
          .firstOrNull;
    }
  }
  // No fetch-by-id transaction API exists; last resort is the payload data.
  if (transaction == null &&
      extra is TransactionFallback &&
      extra.transaction.id == id) {
    transaction = extra.transaction;
  }

  if (transaction == null) {
    return const _NotFoundPage(
      title: 'Transaction',
      message: 'This transaction could not be found.',
    );
  }
  return TransactionDetailPage(
    transaction: transaction,
    transactionDetailBloc: BlocProvider.of<TransactionDetailBloc>(context),
  );
}

Widget _accountDetail(BuildContext context, GoRouterState state) {
  final String id = state.pathParameters['id']!;
  final Object? extra = state.extra;
  final TransactionRepository transactionRepository =
      RepositoryProvider.of<TransactionRepository>(context);
  final AccountRepository accountRepository =
      RepositoryProvider.of<AccountRepository>(context);

  Account? account = extra is Account && extra.id == id ? extra : null;
  if (account == null) {
    final AccountsState accountsState = BlocProvider.of<AccountsBloc>(context)
        .state;
    if (accountsState is AccountsLoaded) {
      account = <Account>[
        ...?accountsState.userAccounts,
        ...?accountsState.familyAccounts,
      ].where((Account a) => a.id == id).firstOrNull;
    }
  }

  Widget build(Account account) => AccountDetailPage(
    account: account,
    transactionRepository: transactionRepository,
    accountRepository: accountRepository,
  );

  if (account != null) {
    return build(account);
  }
  return _AccountLoader(
    load: () => accountRepository.getAccountDetails(id),
    builder: build,
  );
}

Widget _categoryDetail(BuildContext context, GoRouterState state) {
  final String id = state.pathParameters['id']!;
  final Object? extra = state.extra;

  Category? category = extra is Category && extra.id == id ? extra : null;
  if (category == null) {
    final CategoriesState categoriesState = BlocProvider.of<CategoriesBloc>(
      context,
    ).state;
    if (categoriesState is CategoriesLoaded) {
      category = categoriesState.categories
          .where((Category c) => c.id == id)
          .firstOrNull;
    }
  }

  if (category == null) {
    return const _NotFoundPage(
      title: 'Category',
      message: 'This category could not be found.',
    );
  }
  return CategoryDetailPage(
    category: category,
    transactionRepository: RepositoryProvider.of<TransactionRepository>(
      context,
    ),
  );
}

class _AccountLoader extends StatefulWidget {
  const _AccountLoader({required this.load, required this.builder});

  final Future<Account> Function() load;
  final Widget Function(Account account) builder;

  @override
  State<_AccountLoader> createState() => _AccountLoaderState();
}

class _AccountLoaderState extends State<_AccountLoader> {
  late Future<Account> _future = widget.load();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Account>(
      future: _future,
      builder: (BuildContext context, AsyncSnapshot<Account> snapshot) {
        if (snapshot.hasData) {
          return widget.builder(snapshot.data!);
        }
        if (snapshot.hasError) {
          return Scaffold(
            appBar: AppBar(title: const Text('Account')),
            body: PiggyErrorState(
              message: 'This account could not be loaded.',
              onRetry: () => setState(() => _future = widget.load()),
            ),
          );
        }
        return Scaffold(
          appBar: AppBar(title: const Text('Account')),
          body: const Center(child: CircularProgressIndicator()),
        );
      },
    );
  }
}

class _NotFoundPage extends StatelessWidget {
  const _NotFoundPage({required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: PiggyEmptyState(
        title: 'Not found',
        message: message,
        icon: Icons.search_off,
      ),
    );
  }
}
