import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:piggy_flutter/models/user_settings.dart';
import 'package:piggy_flutter/repositories/repositories.dart';

import './bloc.dart';

class SettingsBloc extends Bloc<SettingsEvent, SettingsState> {
  final UserRepository userRepository;

  SettingsBloc({required this.userRepository}) : super(SettingsLoading()) {
    on<SettingsEvent>((event, emit) async {
      if (event is LoadUserSettings) {
        emit(SettingsLoading());

        try {
          var settings = await userRepository.getUserSettings();
          emit(SettingsLoaded(settings: settings));
        } catch (error) {
          emit(SettingsError(errorMessage: error.toString()));
        }
      } else if (event is ChangeDefaultCurrency) {
        emit(SettingsLoading());
        await userRepository.changeDefaultCurrency(event.currencyCode);
        add(LoadUserSettings());
      }
    }, transformer: sequential());

    add(LoadUserSettings());
  }
}
