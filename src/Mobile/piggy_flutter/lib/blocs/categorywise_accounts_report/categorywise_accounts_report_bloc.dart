import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter/widgets.dart';
import 'package:piggy_flutter/models/models.dart';
import 'package:piggy_flutter/repositories/report_repository.dart';

import './bloc.dart';

class CategorywiseAccountsReportBloc
    extends
        Bloc<CategorywiseAccountsReportEvent, CategorywiseAccountsReportState> {
  CategorywiseAccountsReportBloc({required this.reportRepository})
    : assert(reportRepository != null),
      super(CategorywiseAccountsReportLoading()) {
    on<CategorywiseAccountsReportEvent>((event, emit) async {
      if (event is CategorywiseAccountsReportLoad) {
        emit(CategorywiseAccountsReportLoading());
        try {
          final List<CategoryReportGroupedListItem> result =
              await reportRepository.getCategoryReport(event.input);
          emit(CategorywiseAccountsReportLoaded(result: result));
        } catch (error) {
          emit(CategorywiseAccountsReportError());
        }
      }
    }, transformer: sequential());
  }

  final ReportRepository reportRepository;
}
