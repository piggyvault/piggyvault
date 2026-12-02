import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:piggy_flutter/blocs/accounts/accounts.dart';
import 'package:piggy_flutter/models/models.dart';
import 'package:piggy_flutter/repositories/repositories.dart';

import './bloc.dart';

class AccountFormBloc extends Bloc<AccountFormEvent, AccountFormState> {
  AccountFormBloc({required this.accountsBloc, required this.accountRepository})
    : super(InitialAccountFormState()) {
    on<AccountFormEvent>((event, emit) async {
      if (event is AccountFormLoad) {
        if (event.accountId != null) {
          emit(AccountFormLoading());
          try {
            final AccountFormModel? account = await accountRepository
                .getAccountForEdit(event.accountId);
            emit(AccountFormLoaded(account: account));
          } catch (e) {
            emit(AccountFormError());
          }
        } else {
          emit(
            AccountFormLoaded(
              account: AccountFormModel(id: event.accountId, isArchived: false),
            ),
          );
        }
      } else if (event is AccountFormSave) {
        emit(AccountFormSaving());
        try {
          await accountRepository.createOrUpdateAccount(event.account);
          emit(AccountFormSaved());
          accountsBloc.add(LoadAccounts());
        } catch (error) {
          emit(AccountFormError());
        }
      }
    }, transformer: sequential());
  }

  final AccountRepository accountRepository;
  final AccountsBloc accountsBloc;
}
