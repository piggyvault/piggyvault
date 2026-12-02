import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter/cupertino.dart';

import 'package:piggy_flutter/blocs/accounts/accounts.dart';
import 'package:piggy_flutter/blocs/auth/auth.dart';
import 'package:piggy_flutter/blocs/transaction/transaction.dart';
import 'package:piggy_flutter/blocs/transaction_detail/bloc.dart';
import 'package:piggy_flutter/models/tenant_accounts_result.dart';
import 'package:piggy_flutter/repositories/repositories.dart';

class AccountsBloc extends Bloc<AccountsEvent, AccountsState> {
  AccountsBloc({
    required this.accountRepository,
    required this.authBloc,
    required this.transactionsBloc,
    required this.transactionDetailBloc,
  }) : assert(accountRepository != null),
       assert(authBloc != null),
       assert(transactionsBloc != null),
       assert(transactionDetailBloc != null),
       super(AccountsLoading()) {
    on<AccountsEvent>((event, emit) async {
      if (event is LoadAccounts) {
        await _mapLoadAccountsToState(emit);
      }
    }, transformer: sequential());
    authBlocSubscription = authBloc.stream.listen((state) {
      if (state is AuthAuthenticated) {
        add(LoadAccounts());
      }
    });

    transactionBlocSubscription = transactionsBloc.stream.listen((state) {
      if (state is TransactionSaved) {
        add(LoadAccounts());
      }
    });

    transactionDetailBlocSubscription = transactionDetailBloc.stream.listen((
      state,
    ) {
      if (state is TransactionDeleted) {
        add(LoadAccounts());
      }
    });
  }

  final AccountRepository accountRepository;

  final AuthBloc authBloc;
  late StreamSubscription authBlocSubscription;

  final TransactionBloc transactionsBloc;
  late StreamSubscription transactionBlocSubscription;

  final TransactionDetailBloc transactionDetailBloc;
  late StreamSubscription transactionDetailBlocSubscription;

  Future<void> _mapLoadAccountsToState(Emitter<AccountsState> emit) async {
    try {
      final TenantAccountsResult allAccounts = await accountRepository
          .getTenantAccounts();
      emit(
        AccountsLoaded(allAccounts.userAccounts, allAccounts.familyAccounts),
      );
    } catch (e) {
      AccountsNotLoaded();
    }
  }

  @override
  Future<void> close() {
    authBlocSubscription.cancel();
    transactionBlocSubscription.cancel();
    transactionDetailBlocSubscription.cancel();
    return super.close();
  }
}
