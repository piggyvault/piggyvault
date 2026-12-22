import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:piggy_flutter/blocs/auth/auth.dart';
import 'package:piggy_flutter/models/models.dart';
import 'package:piggy_flutter/repositories/piggy_api_client.dart';
import 'package:piggy_flutter/repositories/user_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('profile loading failures', () {
    test('startup failure can be retried', () async {
      final _FakeUserRepository userRepository = _FakeUserRepository(
        tokenPresent: true,
      );
      final AuthBloc authBloc = _TestAuthBloc(userRepository: userRepository);
      addTearDown(authBloc.close);
      addTearDown(userRepository.piggyApiClient.httpClient.close);

      final Future<AuthState> errorState = authBloc.stream.firstWhere(
        (AuthState state) => state is AuthError,
      );
      authBloc.add(AppStarted());
      expect(
        await errorState.timeout(const Duration(seconds: 1)),
        isA<AuthError>(),
      );

      final Future<AuthState> authenticatedState = authBloc.stream.firstWhere(
        (AuthState state) => state is AuthAuthenticated,
      );
      authBloc.add(RetryAuth());
      expect(
        await authenticatedState.timeout(const Duration(seconds: 1)),
        isA<AuthAuthenticated>(),
      );
      expect(userRepository.profileRequests, 2);
    });

    test('login profile failure can be retried', () async {
      final _FakeUserRepository userRepository = _FakeUserRepository(
        tokenPresent: false,
      );
      final AuthBloc authBloc = _TestAuthBloc(userRepository: userRepository);
      addTearDown(authBloc.close);
      addTearDown(userRepository.piggyApiClient.httpClient.close);

      final Future<AuthState> errorState = authBloc.stream.firstWhere(
        (AuthState state) => state is AuthError,
      );
      authBloc.add(const LoggedIn(token: 'token', tenancyName: 'tenant'));
      expect(
        await errorState.timeout(const Duration(seconds: 1)),
        isA<AuthError>(),
      );

      final Future<AuthState> authenticatedState = authBloc.stream.firstWhere(
        (AuthState state) => state is AuthAuthenticated,
      );
      authBloc.add(RetryAuth());
      expect(
        await authenticatedState.timeout(const Duration(seconds: 1)),
        isA<AuthAuthenticated>(),
      );
      expect(userRepository.tokenPresent, isTrue);
      expect(userRepository.profileRequests, 2);
    });
  });
}

class _TestAuthBloc extends AuthBloc {
  _TestAuthBloc({required super.userRepository});

  @override
  Future<void> initOnesignal() async {}
}

class _FakeUserRepository extends UserRepository {
  _FakeUserRepository({required this.tokenPresent})
    : super(
        piggyApiClient: PiggyApiClient(
          httpClient: MockClient((_) async => http.Response('', 500)),
        ),
      );

  bool tokenPresent;
  int profileRequests = 0;

  @override
  Future<bool> isFirstAccess() async => false;

  @override
  Future<bool> hasToken() async => tokenPresent;

  @override
  Future<void> persistToken(String token) async => tokenPresent = true;

  @override
  Future<LoginInformationResult?> getCurrentLoginInformation() async {
    profileRequests++;
    if (profileRequests == 1) {
      throw Exception('Temporary network failure');
    }
    return LoginInformationResult(user: User(id: 1));
  }
}
