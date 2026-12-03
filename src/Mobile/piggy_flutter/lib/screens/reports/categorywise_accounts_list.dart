import 'package:material_ui/material_ui.dart';
import 'package:piggy_flutter/design_system/design_system.dart';
import 'package:piggy_flutter/models/models.dart';
import 'package:piggy_flutter/utils/common.dart';

/// Expense totals per category, each followed by the accounts it was spent
/// from.
class CategorywiseAccountsList extends StatelessWidget {
  const CategorywiseAccountsList({super.key, required this.items});

  final List<CategoryReportGroupedListItem> items;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (int index = 0; index < items.length; index++)
          PiggyEntrance(
            index: index,
            child: _CategorySection(item: items[index]),
          ),
      ],
    );
  }
}

class _CategorySection extends StatelessWidget {
  const _CategorySection({required this.item});

  final CategoryReportGroupedListItem item;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final TextStyle? secondary = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    return PiggySection(
      header: item.categoryName ?? 'Uncategorized',
      children: <Widget>[
        PiggyListTile(
          title: const Text('Total'),
          trailing: PiggyAmountText(
            '${item.totalAmountInDefaultCurrency.toMoney()} Rs',
            type: PiggyAmountType.expense,
            alignment: AlignmentDirectional.centerEnd,
          ),
        ),
        for (final CategoryReportGroupedListItemAccount account
            in item.accounts)
          MergeSemantics(
            child: PiggyListTile(
              title: Text(account.accountName ?? ''),
              subtitle: Text(
                '${account.amountInDefaultCurrency.toMoney()} Rs',
                style: secondary,
              ),
              trailing: PiggyAmountText(
                '${account.amount.toMoney()} ${account.currencyCode ?? ''}'
                    .trim(),
                type: PiggyAmountType.expense,
                alignment: AlignmentDirectional.centerEnd,
                style: theme.textTheme.bodyLarge,
              ),
            ),
          ),
      ],
    );
  }
}
