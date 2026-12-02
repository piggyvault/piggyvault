import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter/cupertino.dart';
import 'package:piggy_flutter/blocs/auth/auth.dart';
import 'package:piggy_flutter/login/login.dart';
import 'package:piggy_flutter/repositories/repositories.dart';

class LoginBloc extends Bloc<LoginEvent, LoginState> {
  final UserRepository userRepository;
  final AuthBloc authBloc;

  LoginBloc({required this.userRepository, required this.authBloc})
    : assert(userRepository != null),
      assert(authBloc != null),
      super(LoginInitial()) {
    on<LoginEvent>((event, emit) async {
      if (event is LoginButtonPressed) {
        emit(LoginLoading());

        try {
          final token = await userRepository.authenticate(
            tenancyName: event.tenancyName,
            usernameOrEmailAddress: event.username,
            password: event.password,
          );

          authBloc.add(LoggedIn(token: token, tenancyName: event.tenancyName));
          emit(LoginInitial());
        } catch (error) {
          emit(LoginFailure(errorMessage: error.toString()));
        }
      }
    }, transformer: sequential());
  }
}
