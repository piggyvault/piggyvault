import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:piggy_flutter/blocs/accounts/accounts.dart';
import 'package:piggy_flutter/blocs/auth/auth.dart';
import 'package:piggy_flutter/blocs/categories/categories_bloc.dart';
import 'package:piggy_flutter/blocs/categories/categories_event.dart';
import 'package:piggy_flutter/blocs/categories/categories_state.dart';
import 'package:piggy_flutter/blocs/transaction/transaction.dart';
import 'package:piggy_flutter/blocs/transaction_detail/bloc.dart';
import 'package:piggy_flutter/models/models.dart';
import 'package:piggy_flutter/repositories/repositories.dart';
import 'package:piggy_flutter/screens/transaction/transaction_form.dart';

void main() {
  testWidgets(
    'transaction form uses glass surfaces and shows transfer fields',
    (tester) async {
      final httpClient = http.Client();
      final apiClient = PiggyApiClient(httpClient: httpClient);
      final transactionRepository = TransactionRepository(
        piggyApiClient: apiClient,
      );
      final transactionBloc = TransactionBloc(
        transactionRepository: transactionRepository,
      );
      final transactionDetailBloc = TransactionDetailBloc(
        transactionRepository: transactionRepository,
      );
      final authBloc = AuthBloc(
        userRepository: UserRepository(piggyApiClient: apiClient),
      );
      final accountsBloc = AccountsBloc(
        accountRepository: _EmptyAccountRepository(apiClient),
        authBloc: authBloc,
        transactionsBloc: transactionBloc,
        transactionDetailBloc: transactionDetailBloc,
      );
      final categoriesBloc = CategoriesBloc(
        categoryRepository: _EmptyCategoryRepository(apiClient),
        authBloc: authBloc,
      );

      addTearDown(() async {
        await accountsBloc.close();
        await categoriesBloc.close();
        await transactionBloc.close();
        await transactionDetailBloc.close();
        await authBloc.close();
        httpClient.close();
      });

      final accountsLoaded = accountsBloc.stream.firstWhere(
        (state) => state is AccountsLoaded,
      );
      accountsBloc.add(LoadAccounts());
      await accountsLoaded;

      final categoriesLoaded = categoriesBloc.stream.firstWhere(
        (state) => state is CategoriesLoaded,
      );
      categoriesBloc.add(CategoriesLoad());
      await categoriesLoaded;

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<AccountsBloc>.value(value: accountsBloc),
            BlocProvider<CategoriesBloc>.value(value: categoriesBloc),
            BlocProvider<TransactionBloc>.value(value: transactionBloc),
          ],
          child: MaterialApp(
            home: TransactionFormPage(transactionsBloc: transactionBloc),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(GlassContainer), findsNWidgets(2));
      expect(find.byType(GlassSegmentedControl), findsOneWidget);
      expect(
        find.text('A few details keep your finances on track.'),
        findsNothing,
      );
      expect(find.text('Add transaction'), findsOneWidget);
      expect(find.byType(GlassButton), findsOneWidget);
      final formScrollable = tester.state<ScrollableState>(
        find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(formScrollable.position.maxScrollExtent, lessThan(200));

      await tester.tap(find.text('Transfer'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('To Account'));
      expect(find.text('To Account'), findsOneWidget);

      await tester.drag(find.byType(ListView), const Offset(0, -1000));
      await tester.pumpAndSettle();
      expect(find.byType(GlassButton), findsOneWidget);
    },
  );
}

class _EmptyAccountRepository extends AccountRepository {
  _EmptyAccountRepository(PiggyApiClient apiClient)
    : super(piggyApiClient: apiClient);

  @override
  Future<TenantAccountsResult> getTenantAccounts() async =>
      TenantAccountsResult(userAccounts: const [], familyAccounts: const []);
}

class _EmptyCategoryRepository extends CategoryRepository {
  _EmptyCategoryRepository(PiggyApiClient apiClient)
    : super(piggyApiClient: apiClient);

  @override
  Future<List<Category>> getTenantCategories() async => const [];
}
