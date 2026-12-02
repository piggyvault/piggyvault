import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter/cupertino.dart';
import 'package:piggy_flutter/repositories/repositories.dart';

import './bloc.dart';

class TransactionDetailBloc
    extends Bloc<TransactionDetailEvent, TransactionDetailState> {
  final TransactionRepository transactionRepository;

  TransactionDetailBloc({required this.transactionRepository})
    : assert(transactionRepository != null),
      super(InitialTransactionDetailState()) {
    on<TransactionDetailEvent>((event, emit) async {
      if (event is DeleteTransaction) {
        emit(TransactionDeleting());
        try {
          await transactionRepository.deleteTransaction(event.transactionId);
          emit(TransactionDeleted());
        } catch (error) {
          emit(TransactionDetailError(errorMessage: error.toString()));
        }
      }
    }, transformer: sequential());
  }
}
