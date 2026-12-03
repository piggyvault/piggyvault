import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:piggy_flutter/blocs/categories/categories_bloc.dart';
import 'package:piggy_flutter/blocs/category_transactions/bloc.dart';
import 'package:piggy_flutter/blocs/transaction/transaction.dart';
import 'package:piggy_flutter/design_system/design_system.dart';
import 'package:piggy_flutter/features/ledger/ledger_screen.dart';
import 'package:piggy_flutter/models/models.dart';
import 'package:piggy_flutter/repositories/repositories.dart';
import 'package:piggy_flutter/utils/common.dart';
import 'package:piggy_flutter/widgets/add_transaction_fab.dart';

import 'category_form.dart';

/// A category's ledger: its icon and name above the category's transactions.
class CategoryDetailPage extends StatefulWidget {
  const CategoryDetailPage({
    super.key,
    required this.category,
    required this.transactionRepository,
    this.animationController,
  });

  final Category category;
  final TransactionRepository transactionRepository;

  /// Unused; kept so existing callers still compile.
  final AnimationController? animationController;

  @override
  State<CategoryDetailPage> createState() => _CategoryDetailPageState();
}

class _CategoryDetailPageState extends State<CategoryDetailPage> {
  late final CategoryLedgerSource _source = CategoryLedgerSource(
    categoryId: widget.category.id,
    bloc: CategoryTransactionsBloc(
      transactionRepository: widget.transactionRepository,
      transactionBloc: BlocProvider.of<TransactionBloc>(context),
    ),
  );

  void _edit() {
    unawaited(
      Navigator.push(
        context,
        MaterialPageRoute<DismissDialogAction>(
          builder: (BuildContext context) => CategoryFormPage(
            category: widget.category,
            title: 'Edit Category',
            categoriesBloc: BlocProvider.of<CategoriesBloc>(context),
          ),
          fullscreenDialog: true,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LedgerScreen(
      title: widget.category.name ?? 'Category',
      source: _source,
      onEdit: _edit,
      editTooltip: 'Edit category',
      primaryAction: const AddTransactionFab(),
      header: CategoryLedgerHeader(category: widget.category),
    );
  }
}

/// The icon / name header of a category ledger.
class CategoryLedgerHeader extends StatelessWidget {
  const CategoryLedgerHeader({super.key, required this.category});

  final Category category;

  @override
  Widget build(BuildContext context) {
    final PiggyTokens tokens = PiggyTokens.of(context);
    final ThemeData theme = Theme.of(context);
    return Row(
      children: <Widget>[
        Container(
          width: 48,
          height: 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: theme.colorScheme.primary.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: Icon(
            getIconOrDefault(category.icon),
            size: 24,
            color: theme.colorScheme.primary,
          ),
        ),
        SizedBox(width: tokens.spacing.l),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                category.name ?? '',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                'Category',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
