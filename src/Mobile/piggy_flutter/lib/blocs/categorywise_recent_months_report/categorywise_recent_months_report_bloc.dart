import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter/widgets.dart';
import 'package:piggy_flutter/models/category_wise_recent_months_report_item.dart';
import 'package:piggy_flutter/repositories/report_repository.dart';

import './bloc.dart';

class CategorywiseRecentMonthsReportBloc
    extends
        Bloc<
          CategorywiseRecentMonthsReportEvent,
          CategorywiseRecentMonthsReportState
        > {
  CategorywiseRecentMonthsReportBloc({required this.reportRepository})
    : assert(reportRepository != null),
      super(CategorywiseRecentMonthsReportLoading()) {
    on<CategorywiseRecentMonthsReportEvent>((event, emit) async {
      if (event is CategorywiseRecentMonthsReportLoad) {
        emit(CategorywiseRecentMonthsReportLoading());
        try {
          final List<CategoryWiseRecentMonthsReportItem> result =
              await reportRepository.getCategoryWiseTransactionSummaryHistory();
          emit(CategorywiseRecentMonthsReportLoaded(result: result));
        } catch (error) {
          emit(CategorywiseRecentMonthsReportError());
        }
      }
    }, transformer: sequential());
  }

  final ReportRepository reportRepository;
}
