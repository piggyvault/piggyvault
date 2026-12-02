import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:piggy_flutter/models/models.dart';
import 'package:piggy_flutter/repositories/account_repository.dart';

import './bloc.dart';

class AccountTypesBloc extends Bloc<AccountTypesEvent, AccountTypesState> {
  AccountTypesBloc({required this.accountRepository})
    : assert(accountRepository != null),
      super(AccountTypesLoading()) {
    on<AccountTypesEvent>((event, emit) async {
      if (event is AccountTypesLoad) {
        emit(AccountTypesLoading());
        try {
          final List<AccountType> accountTypes = await accountRepository
              .getAccountTypes();
          emit(AccountTypesLoaded(accountTypes: accountTypes));
        } catch (error) {
          emit(AccountTypesError());
        }
      }
    }, transformer: sequential());
  }

  final AccountRepository accountRepository;
}
