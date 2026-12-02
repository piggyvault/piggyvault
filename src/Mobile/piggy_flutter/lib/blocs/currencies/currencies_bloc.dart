import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:piggy_flutter/repositories/repositories.dart';

import './bloc.dart';

class CurrenciesBloc extends Bloc<CurrenciesEvent, CurrenciesState> {
  // TODO: move to currency repo
  final AccountRepository accountRepository;

  CurrenciesBloc({required this.accountRepository})
    : super(CurrenciesLoading()) {
    on<CurrenciesEvent>((event, emit) async {
      if (event is LoadCurrencies) {
        emit(CurrenciesLoading());

        try {
          var currencies = await accountRepository.getCurrencies();
          emit(CurrenciesLoaded(currencies: currencies));
        } catch (e) {
          emit(CurrenciesError());
        }
      }
    }, transformer: sequential());
  }
}
