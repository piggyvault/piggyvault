// ignore: deprecated_member_use
import 'dart:async';

import 'package:material_ui/material_ui.dart'
    show MaterialPageRoute, Navigator, NavigatorState, Size;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:piggy_flutter/blocs/auth/auth_bloc.dart';
import 'package:piggy_flutter/blocs/categories/categories.dart';
import 'package:piggy_flutter/blocs/theme_mode/theme_mode.dart';
import 'package:piggy_flutter/models/category.dart';
import 'package:piggy_flutter/repositories/repositories.dart';
import 'package:piggy_flutter/screens/category/category_list.dart';
import 'package:piggy_flutter/app/app.dart';

void main() {
  for (final (size, rightInset) in [
    (const Size(400, 800), 0.0),
    (const Size(466, 678), 84.0),
  ]) {
    testWidgets('category routes open in App at $size with inset $rightInset', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      tester.view.padding = FakeViewPadding(right: rightInset);
      tester.view.viewPadding = FakeViewPadding(right: rightInset);
      addTearDown(tester.view.reset);
      final (bloc, authBloc) = await _createCategoriesBlocs();
      final themeModeCubit = ThemeModeCubit();
      addTearDown(() async {
        await bloc.close();
        await authBloc.close();
        await themeModeCubit.close();
      });

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<ThemeModeCubit>.value(value: themeModeCubit),
            BlocProvider<AuthBloc>.value(value: authBloc),
            BlocProvider<CategoriesBloc>.value(value: bloc),
          ],
          child: App(
            userRepository: _TestUserRepository(),
            transactionRepository: _TestTransactionRepository(),
            accountRepository: _TestAccountRepository(),
            reportRepository: _TestReportRepository(),
          ),
        ),
      );

      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      unawaited(
        navigator.push(
          MaterialPageRoute<void>(builder: (_) => const CategoryListPage()),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Groceries'), findsOneWidget);

      await tester.tap(find.byTooltip('Add new category'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Add Category'), findsOneWidget);
    });
  }
}

Future<(CategoriesBloc, AuthBloc)> _createCategoriesBlocs() async {
  final authBloc = AuthBloc(userRepository: _TestUserRepository());
  final categoriesBloc = CategoriesBloc(
    categoryRepository: _TestCategoryRepository(),
    authBloc: authBloc,
  );
  categoriesBloc.add(CategoriesLoad());
  await categoriesBloc.stream.firstWhere((state) => state is CategoriesLoaded);
  return (categoriesBloc, authBloc);
}

class _TestCategoryRepository implements CategoryRepository {
  @override
  Future<bool> createOrUpdateCategory(Category input) async => true;

  @override
  Future<List<Category>> getTenantCategories() async => [
    Category(id: 'category-id', name: 'Groceries'),
  ];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _TestUserRepository implements UserRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _TestTransactionRepository implements TransactionRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _TestAccountRepository implements AccountRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _TestReportRepository implements ReportRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
