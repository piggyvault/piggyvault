import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:piggy_flutter/blocs/accounts/accounts.dart';
import 'package:piggy_flutter/blocs/auth/auth.dart';
import 'package:piggy_flutter/blocs/categories/categories.dart';
import 'package:piggy_flutter/blocs/recent_transactions/bloc.dart';
import 'package:piggy_flutter/blocs/transaction/transaction_bloc.dart';
import 'package:piggy_flutter/blocs/transaction_detail/bloc.dart';
import 'package:piggy_flutter/blocs/transaction_summary/transaction_summary.dart';
import 'package:piggy_flutter/repositories/repositories.dart';

import '../support/tab_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('auth-dependent blocs load when created after authentication', () async {
    final http.Client httpClient = http.Client();
    final TabEnv env = TabEnv(PiggyApiClient(httpClient: httpClient));
    final AuthBloc authBloc = _AuthenticatedAuthBloc(userRepository: env.users);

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
    final RecentTransactionsBloc recentTransactionsBloc =
        RecentTransactionsBloc(
          transactionDetailBloc: transactionDetailBloc,
          transactionRepository: env.transactions,
          transactionsBloc: transactionBloc,
          authBloc: authBloc,
        );
    final TransactionSummaryBloc transactionSummaryBloc =
        TransactionSummaryBloc(
          transactionDetailBloc: transactionDetailBloc,
          transactionsBloc: transactionBloc,
          authBloc: authBloc,
          transactionRepository: env.transactions,
        );

    addTearDown(() async {
      await transactionSummaryBloc.close();
      await recentTransactionsBloc.close();
      await accountsBloc.close();
      await categoriesBloc.close();
      await transactionDetailBloc.close();
      await transactionBloc.close();
      await authBloc.close();
      httpClient.close();
    });

    await Future.wait<void>(<Future<void>>[
      categoriesBloc.stream
          .firstWhere((state) => state is CategoriesLoaded)
          .then<void>((_) {}),
      accountsBloc.stream
          .firstWhere((state) => state is AccountsLoaded)
          .then<void>((_) {}),
      recentTransactionsBloc.stream
          .firstWhere((state) => state is RecentTransactionsLoaded)
          .then<void>((_) {}),
      transactionSummaryBloc.stream
          .firstWhere((state) => state is TransactionSummaryLoaded)
          .then<void>((_) {}),
    ]).timeout(const Duration(seconds: 2));
  });
}

class _AuthenticatedAuthBloc extends AuthBloc {
  _AuthenticatedAuthBloc({required super.userRepository});

  @override
  AuthState get state => tabAuthenticated();
}
