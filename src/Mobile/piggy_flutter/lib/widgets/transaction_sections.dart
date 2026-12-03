import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:piggy_flutter/app/routes.dart';
import 'package:piggy_flutter/design_system/design_system.dart';
import 'package:piggy_flutter/models/transaction.dart';
import 'package:piggy_flutter/models/transaction_group_item.dart';
import 'package:piggy_flutter/utils/common.dart';

/// Transactions grouped into one [PiggySection] per [TransactionGroupItem],
/// as a sliver for [PiggyScaffold.slivers].
///
/// When [onEdit] / [onDelete] are given, rows that [canModify] accepts get
/// swipe actions for them.
class TransactionSectionsSliver extends StatelessWidget {
  const TransactionSectionsSliver({
    super.key,
    required this.items,
    this.canModify,
    this.onEdit,
    this.onDelete,
  });

  final List<TransactionGroupItem> items;
  final bool Function(Transaction transaction)? canModify;
  final ValueChanged<Transaction>? onEdit;
  final ValueChanged<Transaction>? onDelete;

  @override
  Widget build(BuildContext context) {
    return SliverList.builder(
      itemCount: items.length,
      itemBuilder: (BuildContext context, int index) => PiggyEntrance(
        index: index,
        child: TransactionSection(
          item: items[index],
          canModify: canModify,
          onEdit: onEdit,
          onDelete: onDelete,
        ),
      ),
    );
  }
}

/// A group of transactions with its inflow / outflow totals as the footer.
class TransactionSection extends StatelessWidget {
  const TransactionSection({
    super.key,
    required this.item,
    this.canModify,
    this.onEdit,
    this.onDelete,
  });

  final TransactionGroupItem item;
  final bool Function(Transaction transaction)? canModify;
  final ValueChanged<Transaction>? onEdit;
  final ValueChanged<Transaction>? onDelete;

  @override
  Widget build(BuildContext context) {
    return PiggySection(
      header: item.title ?? '',
      footer:
          'In ${item.totalInflow.toMoney()} · '
          'Out ${item.totalOutflow.abs().toMoney()}',
      children: <Widget>[
        for (final Transaction transaction in item.transactions)
          _row(transaction),
      ],
    );
  }

  Widget _row(Transaction transaction) {
    final Widget tile = TransactionListTile(
      transaction: transaction,
      groupBy: item.groupby,
    );
    final bool modifiable =
        transaction.id != null && (canModify?.call(transaction) ?? true);
    if (!modifiable || (onEdit == null && onDelete == null)) {
      return tile;
    }
    return PiggySwipeActions(
      trailingActions: <PiggySwipeAction>[
        if (onEdit != null)
          PiggySwipeAction(
            icon: Icons.edit,
            label: 'Edit',
            onPressed: () => onEdit!(transaction),
          ),
        if (onDelete != null)
          PiggySwipeAction(
            icon: Icons.delete,
            label: 'Delete',
            destructive: true,
            onPressed: () => onDelete!(transaction),
          ),
      ],
      child: tile,
    );
  }
}

/// A single transaction row; tapping it opens the transaction detail route.
class TransactionListTile extends StatelessWidget {
  const TransactionListTile({
    super.key,
    required this.transaction,
    this.groupBy = TransactionsGroupBy.date,
  });

  final Transaction transaction;
  final TransactionsGroupBy? groupBy;

  static final DateFormat _formatter = DateFormat("EEE, MMM d, ''yy");

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final double amount = transaction.amount ?? 0;
    final PiggyAmountType type = PiggyAmountText.typeForValue(amount);
    final Color accent = PiggyAmountText.colorFor(context, type);
    final String symbol = transaction.accountCurrencySymbol ?? '';
    final String title = groupBy == TransactionsGroupBy.date
        ? transaction.categoryName ?? ''
        : transaction.transactionTime == null
        ? ''
        : _formatter.format(DateTime.parse(transaction.transactionTime!));
    final TextStyle? subtitleStyle = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    return MergeSemantics(
      child: PiggyListTile(
        leading: Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: Icon(
            getIconOrDefault(transaction.categoryIcon),
            size: 20,
            color: accent,
          ),
        ),
        title: Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodyLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        // The running balance lives in the subtitle: ListTile caps the
        // trailing slot's height, which a second line outgrows at large text.
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              "${transaction.description}\n"
              "${transaction.creatorUserName}'s ${transaction.accountName}",
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: subtitleStyle,
            ),
            Text(
              'Balance ${transaction.balance.toMoney()} $symbol',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: subtitleStyle,
            ),
          ],
        ),
        trailing: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.sizeOf(context).width * 0.32,
          ),
          child: PiggyAmountText(
            '${amount.toMoney()} $symbol',
            type: type,
            alignment: AlignmentDirectional.centerEnd,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        onTap: transaction.id == null
            ? null
            : () => context.push(
                Routes.transactionDetail(transaction.id!),
                extra: transaction,
              ),
      ),
    );
  }
}
