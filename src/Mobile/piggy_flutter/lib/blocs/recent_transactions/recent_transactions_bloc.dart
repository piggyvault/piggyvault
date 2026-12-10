import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:intl/intl.dart';
import 'package:piggy_flutter/blocs/auth/auth.dart';
import 'package:piggy_flutter/blocs/transaction/transaction.dart';
import 'package:piggy_flutter/blocs/transaction_detail/bloc.dart';
import 'package:piggy_flutter/models/models.dart';
import 'package:piggy_flutter/repositories/repositories.dart';

import './bloc.dart';

class RecentTransactionsBloc
    extends Bloc<RecentTransactionsEvent, RecentTransactionsState> {
  final AuthBloc authBloc;
  late StreamSubscription authBlocSubscription;

  final TransactionRepository transactionRepository;

  final TransactionBloc transactionsBloc;
  late StreamSubscription transactionBlocSubscription;

  final TransactionDetailBloc transactionDetailBloc;
  late StreamSubscription transactionDetailBlocSubscription;

  RecentTransactionsBloc({
    required this.transactionRepository,
    required this.authBloc,
    required this.transactionsBloc,
    required this.transactionDetailBloc,
  }) : super(const RecentTransactionsEmpty(null)) {
    on<RecentTransactionsEvent>((event, emit) async {
      if (event is FetchRecentTransactions) {
        emit(RecentTransactionsLoading(event.input));
        try {
          final result = await transactionRepository.getTransactions(
            event.input,
          );

          if (result.isEmpty) {
            emit(RecentTransactionsEmpty(event.input));
          } else {
            final DateFormat formatter = DateFormat("EEE, MMM d, ''yy");

            emit(
              RecentTransactionsLoaded(
                allTransactions: result,
                filteredTransactions: result,
                filters: event.input,
                latestTransactionDate: formatter.format(
                  DateTime.parse(result.transactions[0].transactionTime!),
                ),
              ),
            );
          }
        } catch (e) {
          emit(RecentTransactionsError(event.input));
        }
      } else if (event is GroupRecentTransactions) {
        emit(RecentTransactionsLoading(state.filters));
        try {
          final result = await transactionRepository.getTransactions(
            GetTransactionsInput(
              type: 'tenant',
              accountId: null,
              startDate: DateTime.now().add(const Duration(days: -30)),
              endDate: DateTime.now().add(const Duration(days: 1)),
              groupBy: event.groupBy,
            ),
          );

          if (result.isEmpty) {
            emit(RecentTransactionsEmpty(state.filters));
          } else {
            final DateFormat formatter = DateFormat("EEE, MMM d, ''yy");

            emit(
              RecentTransactionsLoaded(
                allTransactions: result,
                filteredTransactions: result,
                filters: state.filters,
                latestTransactionDate: formatter.format(
                  DateTime.parse(result.transactions[0].transactionTime!),
                ),
              ),
            );
          }
        } catch (e) {
          emit(RecentTransactionsError(state.filters));
        }
      } else if (event is FilterRecentTransactions) {
        if (state is RecentTransactionsLoaded) {
          if (event.query == "") {
            emit(
              RecentTransactionsLoaded(
                allTransactions:
                    (state as RecentTransactionsLoaded).allTransactions,
                filteredTransactions:
                    (state as RecentTransactionsLoaded).allTransactions,
                latestTransactionDate:
                    (state as RecentTransactionsLoaded).latestTransactionDate,
                filters: state.filters,
              ),
            );
          } else {
            var filteredTransactions = (state as RecentTransactionsLoaded)
                .allTransactions
                .transactions
                .where(
                  (t) => t.description!.toLowerCase().contains(
                    event.query.toLowerCase(),
                  ),
                )
                .toList();
            var filteredTransactionsResult = TransactionsResult(
              sections: transactionRepository.groupTransactions(
                transactions: filteredTransactions,
                groupBy: TransactionsGroupBy.date,
              ),
              transactions: filteredTransactions,
            );

            emit(
              RecentTransactionsLoaded(
                allTransactions:
                    (state as RecentTransactionsLoaded).allTransactions,
                filteredTransactions: filteredTransactionsResult,
                latestTransactionDate:
                    (state as RecentTransactionsLoaded).latestTransactionDate,
                filters: state.filters,
              ),
            );
          }
        }
      }
    }, transformer: sequential());
    // TODO: DRY
    authBlocSubscription = authBloc.stream.listen((state) {
      if (state is AuthAuthenticated) {
        add(
          FetchRecentTransactions(
            input: GetTransactionsInput(
              type: 'tenant',
              accountId: null,
              startDate: DateTime.now().add(const Duration(days: -30)),
              endDate: DateTime.now().add(const Duration(days: 1)),
              groupBy: TransactionsGroupBy.date,
            ),
          ),
        );
      }
    });
    if (authBloc.state is AuthAuthenticated) {
      add(
        FetchRecentTransactions(
          input: GetTransactionsInput(
            type: 'tenant',
            accountId: null,
            startDate: DateTime.now().add(const Duration(days: -30)),
            endDate: DateTime.now().add(const Duration(days: 1)),
            groupBy: TransactionsGroupBy.date,
          ),
        ),
      );
    }

    transactionBlocSubscription = transactionsBloc.stream.listen((state) {
      if (state is TransactionSaved) {
        add(
          FetchRecentTransactions(
            input: GetTransactionsInput(
              type: 'tenant',
              accountId: null,
              startDate: DateTime.now().add(const Duration(days: -30)),
              endDate: DateTime.now().add(const Duration(days: 1)),
              groupBy: TransactionsGroupBy.date,
            ),
          ),
        );
      }
    });

    transactionDetailBlocSubscription = transactionDetailBloc.stream.listen((
      state,
    ) {
      if (state is TransactionDeleted) {
        add(
          FetchRecentTransactions(
            input: GetTransactionsInput(
              type: 'tenant',
              accountId: null,
              startDate: DateTime.now().add(const Duration(days: -30)),
              endDate: DateTime.now().add(const Duration(days: 1)),
              groupBy: TransactionsGroupBy.date,
            ),
          ),
        );
      }
    });
  }

  @override
  Future<void> close() {
    authBlocSubscription.cancel();
    transactionBlocSubscription.cancel();
    transactionDetailBlocSubscription.cancel();
    return super.close();
  }
}
