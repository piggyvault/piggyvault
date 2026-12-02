import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter/cupertino.dart';
import 'package:piggy_flutter/repositories/repositories.dart';

import './transaction.dart';

class TransactionBloc extends Bloc<TransactionEvent, TransactionState> {
  final TransactionRepository transactionRepository;

  TransactionBloc({required this.transactionRepository})
    : assert(transactionRepository != null),
      super(InitialTransactionsState()) {
    on<TransactionEvent>((event, emit) async {
      if (event is SaveTransaction) {
        emit(SavingTransaction());
        try {
          await transactionRepository.createOrUpdateTransaction(
            event.transactionEditDto,
          );
          emit(TransactionSaved());
        } catch (e) {
          emit(SaveTransactionError());
        }
      } else if (event is DoTransfer) {
        emit(SavingTransaction());
        try {
          await transactionRepository.transfer(event.transferInput);
          emit(TransactionSaved());
        } catch (e) {
          emit(SaveTransactionError());
        }
      }
    }, transformer: sequential());
  }
}
