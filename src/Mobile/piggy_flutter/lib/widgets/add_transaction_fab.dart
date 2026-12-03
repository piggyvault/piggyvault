import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:piggy_flutter/blocs/transaction/transaction.dart';
import 'package:piggy_flutter/design_system/design_system.dart';
import 'package:piggy_flutter/models/account.dart';
import 'package:piggy_flutter/screens/transaction/transaction_form.dart';
import 'package:piggy_flutter/utils/common.dart';

class AddTransactionFab extends StatelessWidget {
  const AddTransactionFab({super.key, this.account});
  final Account? account;

  @override
  Widget build(BuildContext context) {
    return PiggyAddButton(
      tooltip: 'Add new transaction',
      onPressed: () async {
        await Navigator.push(
          context,
          transactionFormRoute<DismissDialogAction>(
            builder: (BuildContext context) => TransactionFormPage(
              transactionsBloc: BlocProvider.of<TransactionBloc>(context),
              account: account,
            ),
          ),
        );
      },
    );
  }
}
