// ignore: deprecated_member_use
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:piggy_flutter/blocs/auth/auth_bloc.dart';
import 'package:piggy_flutter/blocs/categories/categories.dart';
import 'package:piggy_flutter/design_system/design_system.dart';
import 'package:piggy_flutter/models/category.dart';
import 'package:piggy_flutter/repositories/category_repository.dart';
import 'package:piggy_flutter/repositories/user_repository.dart';
import 'package:piggy_flutter/screens/category/category_form.dart';
import 'package:piggy_flutter/screens/category/category_list.dart';
import 'package:piggy_flutter/utils/adaptive_layout.dart';

void main() {
  testWidgets('category list uses the token canvas and aligned row icon', (
    tester,
  ) async {
    _setViewport(tester, const Size(400, 800));
    final (bloc, authBloc) = await _createCategoriesBlocs();
    addTearDown(() async {
      await bloc.close();
      await authBloc.close();
    });

    await tester.pumpWidget(_categoryApp(bloc, const Size(400, 800)));
    await tester.pumpAndSettle();

    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Scaffold &&
            widget.backgroundColor == PiggyTokens.light.canvas,
      ),
      findsOneWidget,
    );
    final rowIcon = find.descendant(
      of: find.byType(ListTile),
      matching: find.byType(Icon),
    );
    expect(rowIcon, findsOneWidget);

    final icon = tester.widget<Icon>(rowIcon);
    expect(icon.size, 24);
    expect(
      tester.getRect(rowIcon).center.dy,
      closeTo(tester.getRect(find.text('Groceries')).center.dy, 1),
    );
  });

  testWidgets('category search filters names and can be cleared', (
    tester,
  ) async {
    const size = Size(400, 800);
    _setViewport(tester, size);
    final (bloc, authBloc) = await _createCategoriesBlocs(
      categories: <Category>[
        Category(id: 'food', name: 'Food'),
        Category(id: 'travel', name: 'Travel'),
      ],
    );
    addTearDown(() async {
      await bloc.close();
      await authBloc.close();
    });

    await tester.pumpWidget(_categoryApp(bloc, size));
    await tester.pumpAndSettle();

    final Finder searchField = find.descendant(
      of: find.byType(PiggySearchBar),
      matching: find.byType(EditableText),
    );
    expect(searchField, findsOneWidget);

    await tester.enterText(searchField, 'foo');
    await tester.pumpAndSettle();
    expect(find.text('Food'), findsOneWidget);
    expect(find.text('Travel'), findsNothing);

    await tester.enterText(searchField, 'missing');
    await tester.pumpAndSettle();
    expect(find.text('No matching categories'), findsOneWidget);

    await tester.tap(find.text('Clear search'));
    await tester.pumpAndSettle();
    expect(find.text('Food'), findsOneWidget);
    expect(find.text('Travel'), findsOneWidget);
  });

  testWidgets('compact category list keeps the add button as a FAB', (
    tester,
  ) async {
    _setViewport(tester, const Size(400, 800));
    final (bloc, authBloc) = await _createCategoriesBlocs();
    addTearDown(() async {
      await bloc.close();
      await authBloc.close();
    });

    await tester.pumpWidget(_categoryApp(bloc, const Size(400, 800)));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Add new category'), findsOneWidget);
    expect(find.byType(SideStripPortal), findsNothing);
  });

  testWidgets('landscape without a wide inset keeps the add button as a FAB', (
    tester,
  ) async {
    const size = Size(800, 400);
    _setViewport(tester, size);
    final (bloc, authBloc) = await _createCategoriesBlocs();
    addTearDown(() async {
      await bloc.close();
      await authBloc.close();
    });

    await tester.pumpWidget(_categoryApp(bloc, size));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Add new category'), findsOneWidget);
    expect(find.byType(SideStripPortal), findsNothing);
  });

  for (final side in VerticalControlsSide.values) {
    testWidgets('category add action uses the $side side strip', (
      tester,
    ) async {
      const size = Size(466, 678);
      final insets = side == VerticalControlsSide.left
          ? const EdgeInsets.only(left: 84)
          : const EdgeInsets.only(right: 84);
      _setViewport(tester, size);
      final (bloc, authBloc) = await _createCategoriesBlocs();
      addTearDown(() async {
        await bloc.close();
        await authBloc.close();
      });

      await tester.pumpWidget(_categoryApp(bloc, size, insets: insets));
      await tester.pumpAndSettle();

      final addButton = find.byTooltip('Add new category');
      expect(addButton, findsOneWidget);
      final buttonRect = tester.getRect(addButton);
      if (side == VerticalControlsSide.left) {
        expect(buttonRect.right, lessThanOrEqualTo(84));
      } else {
        expect(buttonRect.left, greaterThanOrEqualTo(382));
      }

      await tester.tap(addButton);
      await tester.pumpAndSettle();
      expect(find.text('Add Category'), findsOneWidget);

      Navigator.of(tester.element(find.text('Add Category'))).pop();
      await tester.pumpAndSettle();
      expect(find.text('Categories'), findsOneWidget);
    });
  }

  testWidgets('category form aligns its icon picker and name field', (
    tester,
  ) async {
    const size = Size(400, 800);
    _setViewport(tester, size);
    final (bloc, authBloc) = await _createCategoriesBlocs();
    addTearDown(() async {
      await bloc.close();
      await authBloc.close();
    });

    await tester.pumpWidget(_categoryApp(bloc, size));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Add new category'));
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byType(CategoryFormPage),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Scaffold &&
              widget.backgroundColor == PiggyTokens.light.canvas,
        ),
      ),
      findsOneWidget,
    );

    final iconPicker = find.byKey(const Key('category-icon-picker-control'));
    final categoryName = find.byType(TextField);
    expect(iconPicker, findsOneWidget);
    expect(categoryName, findsOneWidget);
    expect(
      tester.getSize(iconPicker).height,
      closeTo(tester.getSize(categoryName).height, 1),
    );
    expect(
      tester.getRect(iconPicker).center.dy,
      closeTo(tester.getRect(categoryName).center.dy, 1),
    );
  });
}

void _setViewport(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Widget _categoryApp(
  CategoriesBloc bloc,
  Size size, {
  EdgeInsets insets = EdgeInsets.zero,
}) {
  final mediaQuery = MediaQueryData(
    size: size,
    padding: insets,
    viewPadding: insets,
  );

  return MediaQuery(
    data: mediaQuery,
    child: AdaptiveFrame(
      child: BlocProvider<CategoriesBloc>.value(
        value: bloc,
        child: const MaterialApp(
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: CategoryListPage(),
        ),
      ),
    ),
  );
}

Future<(CategoriesBloc, AuthBloc)> _createCategoriesBlocs({
  List<Category>? categories,
}) async {
  final authBloc = AuthBloc(userRepository: _TestUserRepository());
  final categoriesBloc = CategoriesBloc(
    categoryRepository: _TestCategoryRepository(categories: categories),
    authBloc: authBloc,
  );
  categoriesBloc.add(CategoriesLoad());
  await categoriesBloc.stream.firstWhere((state) => state is CategoriesLoaded);
  return (categoriesBloc, authBloc);
}

class _TestCategoryRepository implements CategoryRepository {
  _TestCategoryRepository({this.categories});

  final List<Category>? categories;

  @override
  Future<bool> createOrUpdateCategory(Category input) async => true;

  @override
  Future<List<Category>> getTenantCategories() async =>
      categories ?? <Category>[Category(id: 'category-id', name: 'Groceries')];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _TestUserRepository implements UserRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
