import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:piggy_flutter/blocs/auth/auth.dart';
import 'package:piggy_flutter/blocs/transaction/transaction.dart';
import 'package:piggy_flutter/blocs/transaction_detail/bloc.dart';
import 'package:piggy_flutter/blocs/transaction_summary/transaction_summary.dart';

import 'dart:developer' as developer;

import 'package:piggy_flutter/repositories/repositories.dart';

class TransactionSummaryBloc
    extends Bloc<TransactionSummaryEvent, TransactionSummaryState> {
  final AuthBloc authBloc;
  late StreamSubscription authBlocSubscription;

  final TransactionBloc transactionsBloc;
  late StreamSubscription transactionBlocSubscription;

  final TransactionDetailBloc transactionDetailBloc;
  late StreamSubscription transactionDetailBlocSubscription;

  final TransactionRepository transactionRepository;

  TransactionSummaryBloc({
    required this.transactionRepository,
    required this.authBloc,
    required this.transactionsBloc,
    required this.transactionDetailBloc,
  }) : super(TransactionSummaryEmpty()) {
    on<TransactionSummaryEvent>((event, emit) async {
      if (event is RefreshTransactionSummary) emit(TransactionSummaryLoading());
      try {
        final summary = await transactionRepository.getTransactionSummary(
          'month',
        );
        emit(TransactionSummaryLoaded(summary: summary));
      } catch (error, stackTrace) {
        developer.log(
          '$error',
          name: 'TransactionSummaryBloc',
          error: error,
          stackTrace: stackTrace,
        );
        emit(TransactionSummaryError());
      }
    }, transformer: sequential());
    authBlocSubscription = authBloc.stream.listen((state) {
      if (state is AuthAuthenticated) {
        add(RefreshTransactionSummary());
      }
    });
    if (authBloc.state is AuthAuthenticated) {
      add(RefreshTransactionSummary());
    }

    transactionBlocSubscription = transactionsBloc.stream.listen((state) {
      if (state is TransactionSaved) {
        add(RefreshTransactionSummary());
      }
    });

    transactionDetailBlocSubscription = transactionDetailBloc.stream.listen((
      state,
    ) {
      if (state is TransactionDeleted) {
        add(RefreshTransactionSummary());
      }
    });
  }

  @override
  Future<void> close() {
    authBlocSubscription.cancel();
    transactionDetailBlocSubscription.cancel();
    transactionBlocSubscription.cancel();
    return super.close();
  }
}
