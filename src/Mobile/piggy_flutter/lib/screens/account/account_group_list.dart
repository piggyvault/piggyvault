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
    final ColorScheme colors = theme.colorScheme;
    final String accountType = account.accountType?.toLowerCase() ?? '';
    final IconData icon = _iconForAccountType(accountType);
    final Color iconBackground = accountType.contains('saving')
        ? colors.tertiaryContainer
        : accountType.contains('credit') || accountType.contains('card')
        ? colors.secondaryContainer
        : colors.primaryContainer;
    final Color iconColor = accountType.contains('saving')
        ? colors.onTertiaryContainer
        : accountType.contains('credit') || accountType.contains('card')
        ? colors.onSecondaryContainer
        : colors.onPrimaryContainer;
    final List<String> details = <String>[
      if (account.accountType?.isNotEmpty ?? false) account.accountType!,
      if (account.currencyCode?.isNotEmpty ?? false) account.currencyCode!,
      if (account.isArchived) 'Archived',
    ];

    return MergeSemantics(
      child: PiggyListTile(
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: iconBackground,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Icon(icon, color: iconColor),
        ),
        title: Text(account.name ?? ''),
        subtitle: details.isEmpty ? null : Text(details.join(' · ')),
        trailing: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.sizeOf(context).width * 0.4,
          ),
          child: PiggyAmountText(
            '${balance.toMoney()} ${account.currencySymbol ?? ''}',
            type: balance < 0
                ? PiggyAmountType.expense
                : PiggyAmountType.neutral,
            alignment: AlignmentDirectional.centerEnd,
          ),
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

IconData _iconForAccountType(String accountType) {
  if (accountType.contains('saving')) {
    return Icons.savings_outlined;
  }
  if (accountType.contains('cash')) {
    return Icons.payments_outlined;
  }
  if (accountType.contains('credit') || accountType.contains('card')) {
    return Icons.credit_card_outlined;
  }
  if (accountType.contains('current') ||
      accountType.contains('checking') ||
      accountType.contains('bank')) {
    return Icons.account_balance_outlined;
  }
  if (accountType.contains('investment') || accountType.contains('brokerage')) {
    return Icons.trending_up;
  }
  if (accountType.contains('loan')) {
    return Icons.request_quote_outlined;
  }
  return Icons.account_balance_wallet_outlined;
}
