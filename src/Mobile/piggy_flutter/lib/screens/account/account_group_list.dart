import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:piggy_flutter/app/routes.dart';
import 'package:piggy_flutter/design_system/design_system.dart';
import 'package:piggy_flutter/models/account.dart';
import 'package:piggy_flutter/utils/common.dart';

/// A titled [PiggySection] of accounts with their balances.
class AccountGroupList extends StatelessWidget {
  const AccountGroupList({
    super.key,
    required this.accounts,
    required this.title,
  });

  final List<Account> accounts;
  final String title;

  @override
  Widget build(BuildContext context) {
    return PiggySection(
      header: title,
      children: <Widget>[
        for (final Account account in accounts)
          AccountListTile(account: account),
      ],
    );
  }
}

/// An account row; tapping it opens the account detail route.
class AccountListTile extends StatelessWidget {
  const AccountListTile({super.key, required this.account});

  final Account account;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final double balance = account.currentBalance ?? 0;
    final Widget trailing = account.isArchived
        ? Text(
            'Archived',
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          )
        : PiggyAmountText(
            '${account.currentBalance.toMoney()} ${account.currencySymbol ?? ''}',
            type: balance < 0
                ? PiggyAmountType.expense
                : PiggyAmountType.neutral,
            alignment: AlignmentDirectional.centerEnd,
          );

    return MergeSemantics(
      child: PiggyListTile(
        leading: Icon(
          Icons.account_balance_wallet,
          color: theme.colorScheme.onSurfaceVariant,
        ),
        title: Text(account.name ?? ''),
        subtitle: account.accountType == null
            ? null
            : Text(account.accountType!),
        trailing: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.sizeOf(context).width * 0.4,
          ),
          child: trailing,
        ),
        onTap: account.id == null
            ? null
            : () => context.push(
                Routes.accountDetail(account.id!),
                extra: account,
              ),
      ),
    );
  }
}
