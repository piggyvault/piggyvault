import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:piggy_flutter/app/routes.dart';
import 'package:piggy_flutter/blocs/categories/categories.dart';
import 'package:piggy_flutter/design_system/design_system.dart';
import 'package:piggy_flutter/models/category.dart';
import 'package:piggy_flutter/screens/category/category_form.dart';
import 'package:piggy_flutter/utils/common.dart';
import 'package:piggy_flutter/widgets/adaptive_primary_action.dart';
import 'package:piggy_flutter/widgets/tab_page.dart';

/// The tenant's categories, driven by [CategoriesBloc].
class CategoryListPage extends StatefulWidget {
  const CategoryListPage({super.key, this.animationController});

  /// Unused; kept so existing callers still compile.
  final AnimationController? animationController;

  @override
  State<CategoryListPage> createState() => _CategoryListPageState();
}

class _CategoryListPageState extends State<CategoryListPage> {
  final TextEditingController _searchController = TextEditingController();

  static final List<Category> _placeholderCategories = <Category>[
    for (int index = 0; index < 6; index++)
      Category(id: null, name: 'Category name'),
  ];

  static void _reload(BuildContext context) =>
      context.read<CategoriesBloc>().add(CategoriesLoad());

  static Future<void> _refresh(BuildContext context) {
    final CategoriesBloc bloc = context.read<CategoriesBloc>();
    final Future<void> settled = waitForState<CategoriesState>(
      bloc.stream,
      (CategoriesState state) =>
          state is CategoriesLoaded || state is CategoriesNotLoaded,
    );
    bloc.add(CategoriesLoad());
    return settled;
  }

  Future<void> _addCategory(BuildContext context) async {
    await Navigator.push(
      context,
      MaterialPageRoute<DismissDialogAction>(
        builder: (BuildContext context) => CategoryFormPage(
          title: 'Add Category',
          categoriesBloc: BlocProvider.of<CategoriesBloc>(context),
        ),
        fullscreenDialog: true,
      ),
    );
  }

  void _onSearchChanged(String _) => setState(() {});

  void _clearSearch() {
    _searchController.clear();
    setState(() {});
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AdaptivePrimaryAction(
      action: PiggyAddButton(
        tooltip: 'Add new category',
        onPressed: () => unawaited(_addCategory(context)),
      ),
      builder: (BuildContext context, Widget? fab) =>
          BlocBuilder<CategoriesBloc, CategoriesState>(
            // Save outcomes are reported by the form; keep showing the list.
            buildWhen: (CategoriesState previous, CategoriesState current) =>
                current is! CategorySaved && current is! CategorySaveFailure,
            builder: (BuildContext context, CategoriesState state) =>
                PiggyScaffold(
                  title: 'Categories',
                  onRefresh: () => _refresh(context),
                  searchBar: PiggySearchBar(
                    controller: _searchController,
                    placeholder: 'Search categories',
                    onChanged: _onSearchChanged,
                    onCancel: _clearSearch,
                  ),
                  floatingActionButton: fab,
                  slivers: _body(context, state),
                ),
          ),
    );
  }

  List<Widget> _body(BuildContext context, CategoriesState state) {
    if (state is CategoriesLoaded) {
      final String query = _searchController.text.trim().toLowerCase();
      final List<Category> categories = query.isEmpty
          ? state.categories
          : state.categories
                .where(
                  (Category category) =>
                      category.name?.toLowerCase().contains(query) ?? false,
                )
                .toList();
      if (categories.isEmpty && query.isNotEmpty) {
        return <Widget>[
          SliverFillRemaining(
            hasScrollBody: false,
            child: PiggyEmptyState(
              title: 'No matching categories',
              message: 'Nothing matches "${_searchController.text}".',
              icon: Icons.search_off,
              actionLabel: 'Clear search',
              onAction: _clearSearch,
            ),
          ),
        ];
      }
      if (categories.isEmpty) {
        return <Widget>[
          SliverFillRemaining(
            hasScrollBody: false,
            child: PiggyEmptyState(
              title: 'No categories yet',
              message: 'Add a category to organise your transactions.',
              icon: Icons.category_outlined,
              actionLabel: 'Add category',
              onAction: () => unawaited(_addCategory(context)),
            ),
          ),
        ];
      }
      return <Widget>[
        SliverToBoxAdapter(
          child: PiggyEntrance(
            child: PiggySection(
              children: <Widget>[
                for (final Category category in categories)
                  CategoryListTile(category: category),
              ],
            ),
          ),
        ),
      ];
    }
    if (state is CategoriesNotLoaded) {
      return <Widget>[
        SliverFillRemaining(
          hasScrollBody: false,
          child: PiggyErrorState(
            message: 'Categories could not be loaded.',
            onRetry: () => _reload(context),
          ),
        ),
      ];
    }
    return <Widget>[
      SliverToBoxAdapter(
        child: PiggySkeleton(
          child: PiggySection(
            children: <Widget>[
              for (final Category category in _placeholderCategories)
                CategoryListTile(category: category),
            ],
          ),
        ),
      ),
    ];
  }
}

/// A category row with its stored FontAwesome icon; opens the category
/// ledger.
class CategoryListTile extends StatelessWidget {
  const CategoryListTile({super.key, required this.category});

  final Category category;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return MergeSemantics(
      child: PiggyListTile(
        leading: SizedBox(
          width: 40,
          height: 40,
          child: Center(
            child: Icon(
              getIconOrDefault(category.icon),
              size: 24,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        title: Text(
          category.name ?? '',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        onTap: category.id == null
            ? null
            : () => context.push(
                Routes.categoryDetail(category.id!),
                extra: category,
              ),
      ),
    );
  }
}
