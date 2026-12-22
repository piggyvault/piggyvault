import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter/foundation.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';
import 'package:piggy_flutter/blocs/auth/auth.dart';
import 'package:piggy_flutter/models/login_information_result.dart';

import 'package:piggy_flutter/repositories/repositories.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc({required this.userRepository}) : super(AuthUninitialized()) {
    on<AuthEvent>((event, emit) async {
      if (event is AppStarted) {
        await initOnesignal();
        final bool isFirstAccess = await userRepository.isFirstAccess();
        if (isFirstAccess) {
          emit(FirstAccess());
        } else {
          final bool hasToken = await userRepository.hasToken();
          if (hasToken) {
            await _loadCurrentUser(emit);
          } else {
            emit(AuthUnauthenticated());
          }
        }
      } else if (event is LoggedIn) {
        emit(AuthLoading());
        await userRepository.persistToken(event.token!);

        try {
          await OneSignal.User.addTagWithKey(
            'tenancyName',
            event.tenancyName.trim().toLowerCase(),
          );
        } catch (e) {
          // print(e);
        }

        await _loadCurrentUser(emit);
      } else if (event is RetryAuth) {
        emit(AuthLoading());
        try {
          if (await userRepository.hasToken()) {
            await _loadCurrentUser(emit);
          } else {
            emit(AuthUnauthenticated());
          }
        } catch (error) {
          emit(AuthError());
        }
      } else if (event is LoggedOut) {
        emit(AuthLoading());

        try {
          await OneSignal.User.removeTag('tenancyName');
        } catch (error) {
          // print(error);
        }
        await userRepository.deleteToken();
        emit(AuthUnauthenticated());
      }
    }, transformer: sequential());
  }

  final UserRepository userRepository;

  Future<void> _loadCurrentUser(Emitter<AuthState> emit) async {
    try {
      final LoginInformationResult? result = await userRepository
          .getCurrentLoginInformation();
      if (result == null || result.user == null || result.user!.id == null) {
        emit(AuthUnauthenticated());
      } else {
        emit(AuthAuthenticated(user: result.user, tenant: result.tenant));
      }
    } catch (error) {
      emit(AuthError());
    }
  }

  // Platform messages are asynchronous, so we initialize in an async method.
  Future<void> initOnesignal() async {
    try {
      // TODO(abhith) : use secrets
      await OneSignal.initialize('9bf198c9-442b-4619-b5c9-759fc250f15b');

      await OneSignal.Notifications.requestPermission(true);
    } catch (error) {
      debugPrint(error.toString());
    }
  }
}
