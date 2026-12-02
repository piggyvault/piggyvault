import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter/cupertino.dart';
import 'package:piggy_flutter/repositories/repositories.dart';

import './bloc.dart';

class TransactionCommentsBloc
    extends Bloc<TransactionCommentsEvent, TransactionCommentsState> {
  final TransactionRepository transactionRepository;

  TransactionCommentsBloc({required this.transactionRepository})
    : assert(transactionRepository != null),
      super(TransactionCommentsLoading()) {
    on<TransactionCommentsEvent>((event, emit) async {
      if (event is PostTransactionComment) {
        emit(TransactionCommentsLoading());
        try {
          await transactionRepository.createOrUpdateTransactionComment(
            event.transactionId,
            event.comment,
          );
          add(LoadTransactionComments(transactionId: event.transactionId));
        } catch (error) {
          emit(TransactionCommentsError(errorMessage: error.toString()));
        }
      } else if (event is LoadTransactionComments) {
        emit(TransactionCommentsLoading());
        try {
          final comments = await transactionRepository.getTransactionComments(
            event.transactionId,
          );

          emit(TransactionCommentsLoaded(comments: comments));
        } catch (error) {
          emit(TransactionCommentsError(errorMessage: error.toString()));
        }
      }
    }, transformer: sequential());
  }
}
