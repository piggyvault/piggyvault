import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_simple_calculator/flutter_simple_calculator.dart';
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
import 'package:piggy_flutter/design_system/design_system.dart';
import 'package:piggy_flutter/models/models.dart';
import 'package:piggy_flutter/repositories/repositories.dart';
import 'package:piggy_flutter/screens/transaction/transaction_form.dart';

void main() {
  testWidgets('transaction form uses shared cards and shows transfer fields', (
    tester,
  ) async {
    final originalPhysicalSize = tester.view.physicalSize;
    final originalDevicePixelRatio = tester.view.devicePixelRatio;
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.physicalSize = originalPhysicalSize;
      tester.view.devicePixelRatio = originalDevicePixelRatio;
    });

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

    await tester.ensureVisible(find.text('Select a category'));
    await tester.tap(find.text('Select a category'));
    await tester.pumpAndSettle();
    expect(find.text('Choose a category'), findsOneWidget);
    expect(find.text('Category 01'), findsOneWidget);
    expect(find.text('Category 12'), findsNothing);

    final categoryList = find.descendant(
      of: find.byType(PiggySheet),
      matching: find.byType(ListView),
    );
    expect(
      tester.getSize(categoryList).height,
      greaterThan(MediaQuery.sizeOf(tester.element(categoryList)).height * 0.6),
    );
    final categoryScrollable = find.descendant(
      of: categoryList,
      matching: find.byType(Scrollable),
    );
    await tester.scrollUntilVisible(
      find.text('Category 12'),
      300,
      scrollable: categoryScrollable,
    );
    expect(find.text('Category 12'), findsOneWidget);

    await tester.enterText(
      find.descendant(
        of: find.byType(PiggySearchBar),
        matching: find.byType(EditableText),
      ),
      'trans',
    );
    await tester.pumpAndSettle();
    expect(find.text('Category 01'), findsNothing);
    expect(find.text('Transport'), findsOneWidget);

    await tester.tap(find.text('Transport'));
    await tester.pumpAndSettle();
    expect(find.text('Transport'), findsOneWidget);
    expect(find.text('Select a category'), findsNothing);

    final accountField = find.text('Choose an account').first;
    await tester.ensureVisible(accountField);
    await tester.tap(accountField);
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(PiggySheet),
        matching: find.text('Choose an account'),
      ),
      findsOneWidget,
    );
    expect(find.text('Everyday Checking'), findsOneWidget);
    expect(find.text('Savings'), findsOneWidget);
    expect(find.text('Account 12'), findsNothing);
    final accountList = find.descendant(
      of: find.byType(PiggySheet),
      matching: find.byType(ListView),
    );
    expect(
      tester.getSize(accountList).height,
      greaterThan(MediaQuery.sizeOf(tester.element(accountList)).height * 0.6),
    );
    final accountScrollable = find.descendant(
      of: accountList,
      matching: find.byType(Scrollable),
    );
    await tester.scrollUntilVisible(
      find.text('Account 12'),
      300,
      scrollable: accountScrollable,
    );
    expect(find.text('Account 12'), findsOneWidget);
    await tester.enterText(
      find.descendant(
        of: find.byType(PiggySearchBar),
        matching: find.byType(EditableText),
      ),
      'sav',
    );
    await tester.pumpAndSettle();
    expect(find.text('Everyday Checking'), findsNothing);
    expect(find.text('Savings'), findsOneWidget);
    await tester.tap(find.text('Savings'));
    await tester.pumpAndSettle();
    expect(find.text('Savings'), findsOneWidget);

    final amountField = tester.widget<TextFormField>(
      find.byType(TextFormField).first,
    );
    expect(amountField.initialValue, isEmpty);

    await tester.tap(find.byType(TextFormField).first);
    await tester.pumpAndSettle();
    expect(find.text('Enter amount'), findsOneWidget);
    expect(find.byType(SimpleCalculator), findsOneWidget);
    final calculatorSheet = tester.widget<GlassModalSheet>(
      find.byType(GlassModalSheet),
    );
    expect(calculatorSheet.detents, const <GlassSheetDetent>{
      GlassSheetDetent.medium,
    });
    expect(calculatorSheet.halfSize, 0.75);
    expect(
      tester
          .getRect(find.byKey(const ValueKey('calculator-use-amount')))
          .bottom,
      lessThanOrEqualTo(
        tester
                .getRect(
                  find.ancestor(
                    of: find.byKey(const ValueKey('calculator-use-amount')),
                    matching: find.byType(SingleChildScrollView),
                  ),
                )
                .bottom +
            1,
      ),
    );

    Future<void> tapCalculatorKey(String key) async {
      final keyFinder = find
          .descendant(
            of: find.byKey(const ValueKey('amount-calculator')),
            matching: find.text(key),
          )
          .last;
      await tester.ensureVisible(keyFinder);
      await tester.tap(keyFinder);
      await tester.pump();
    }

    for (final key in ['1', '2', '+', '3', '×', '2', '=']) {
      await tapCalculatorKey(key);
    }
    expect(
      tester.widget<GlassModalSheet>(find.byType(GlassModalSheet)).detents,
      const <GlassSheetDetent>{GlassSheetDetent.medium},
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('amount-calculator')),
        matching: find.text('18'),
      ),
      findsOneWidget,
    );
    await tester.ensureVisible(
      find.byKey(const ValueKey('calculator-use-amount')),
    );
    await tester.tap(find.byKey(const ValueKey('calculator-use-amount')));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<TextFormField>(find.byType(TextFormField).first)
          .initialValue,
      '18',
    );

    await tester.tap(find.byType(TextFormField).first);
    await tester.pumpAndSettle();
    await tapCalculatorKey('C');
    await tapCalculatorKey('AC');
    await tapCalculatorKey('÷');
    await tapCalculatorKey('0');
    await tapCalculatorKey('=');
    await tester.tap(find.byKey(const ValueKey('calculator-use-amount')));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid amount or calculation.'), findsOneWidget);

    await tapCalculatorKey('AC');
    await tapCalculatorKey('2');
    await tester.tap(find.byKey(const ValueKey('calculator-use-amount')));
    await tester.pumpAndSettle();

    expect(find.byType(PiggyCard), findsNWidgets(2));
    expect(find.byType(PiggySegmentedControl<String>), findsOneWidget);
    expect(
      find.text('A few details keep your finances on track.'),
      findsNothing,
    );
    expect(find.text('Add transaction'), findsOneWidget);
    expect(_saveButton, findsOneWidget);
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
    final destinationAccountField = find.text('Choose an account').last;
    await tester.ensureVisible(destinationAccountField);
    await tester.tap(destinationAccountField);
    await tester.pumpAndSettle();
    expect(find.text('Everyday Checking'), findsOneWidget);
    await tester.tap(find.text('Everyday Checking'));
    await tester.pumpAndSettle();

    await tester.drag(find.byType(ListView), const Offset(0, -1000));
    await tester.pumpAndSettle();
    expect(_saveButton, findsOneWidget);

    final descriptionField = find.descendant(
      of: find.byType(PiggyTextField),
      matching: find.byType(EditableText),
    );
    await tester.tap(descriptionField);
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pumpAndSettle();
    expect(_saveButton, findsOneWidget);
    final double keyboardTop =
        MediaQuery.sizeOf(tester.element(_saveButton)).height -
        tester.view.viewInsets.bottom;
    expect(tester.getRect(_saveButton).bottom, lessThanOrEqualTo(keyboardTop));
  });
}

final Finder _saveButton = find.byWidgetPredicate(
  (Widget widget) =>
      widget is PiggyButton && widget.key == const ValueKey('transaction-save'),
  description: 'PiggyButton (save transaction)',
);

class _EmptyAccountRepository extends AccountRepository {
  _EmptyAccountRepository(PiggyApiClient apiClient)
    : super(piggyApiClient: apiClient);

  @override
  Future<TenantAccountsResult> getTenantAccounts() async =>
      TenantAccountsResult(
        userAccounts: <Account>[
          Account(
            'checking',
            'Everyday Checking',
            'Checking',
            r'$',
            1200,
            'USD',
            false,
          ),
          Account('savings', 'Savings', 'Savings', r'$', 5000, 'USD', false),
          for (int index = 1; index <= 12; index++)
            Account(
              'account-$index',
              'Account ${index.toString().padLeft(2, '0')}',
              'Checking',
              r'$',
              1200,
              'USD',
              false,
            ),
        ],
        familyAccounts: const [],
      );
}

class _EmptyCategoryRepository extends CategoryRepository {
  _EmptyCategoryRepository(PiggyApiClient apiClient)
    : super(piggyApiClient: apiClient);

  @override
  Future<List<Category>> getTenantCategories() async => <Category>[
    for (int index = 1; index <= 12; index++)
      Category(
        id: 'category-$index',
        name: 'Category ${index.toString().padLeft(2, '0')}',
      ),
    Category(id: 'groceries', name: 'Groceries'),
    Category(id: 'transport', name: 'Transport'),
  ];
}
