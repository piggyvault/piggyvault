import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:piggy_flutter/design_system/design_system.dart';
import 'package:piggy_flutter/login/login.dart';
import 'package:piggy_flutter/utils/uidata.dart';
import 'package:piggy_flutter/widgets/auth_hero.dart';

class LoginForm extends StatefulWidget {
  const LoginForm({super.key});

  /// Keeps the form readable on tablets and in landscape.
  static const double maxWidth = 420;

  @override
  State<LoginForm> createState() => _LoginFormState();
}

class _LoginFormState extends State<LoginForm> {
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _tenancyNameController = TextEditingController();

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    _tenancyNameController.dispose();
    super.dispose();
  }

  void _onLoginButtonPressed() {
    BlocProvider.of<LoginBloc>(context).add(
      LoginButtonPressed(
        tenancyName: _tenancyNameController.text.trim(),
        username: _usernameController.text.trim(),
        password: _passwordController.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final PiggyTokens tokens = PiggyTokens.of(context);
    return BlocListener<LoginBloc, LoginState>(
      listener: (context, state) {
        if (state is LoginFailure) {
          PiggyToast.show(
            context,
            message: state.errorMessage,
            type: PiggyToastType.error,
          );
        }
      },
      child: BlocBuilder<LoginBloc, LoginState>(
        builder: (context, state) {
          final bool loading = state is LoginLoading;
          return AuthBackdrop(
            child: SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: EdgeInsets.all(tokens.spacing.xl),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: LoginForm.maxWidth,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        const AuthHero(
                          subtitle:
                              'Welcome to ${UIData.appName}. '
                              'Sign in to continue',
                        ),
                        SizedBox(height: tokens.spacing.xxl),
                        PiggyCard(
                          padding: EdgeInsets.all(tokens.spacing.xl),
                          child: AutofillGroup(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: <Widget>[
                                PiggyTextField(
                                  controller: _tenancyNameController,
                                  label: 'Family',
                                  hint: 'Enter your family name',
                                  prefixIcon: Icons.family_restroom,
                                  keyboardType: TextInputType.emailAddress,
                                  textInputAction: TextInputAction.next,
                                  enabled: !loading,
                                ),
                                SizedBox(height: tokens.spacing.l),
                                PiggyTextField(
                                  controller: _usernameController,
                                  label: 'Username',
                                  hint: 'Enter your username',
                                  prefixIcon: Icons.person_outline,
                                  keyboardType: TextInputType.emailAddress,
                                  textInputAction: TextInputAction.next,
                                  enabled: !loading,
                                ),
                                SizedBox(height: tokens.spacing.l),
                                PiggyTextField(
                                  controller: _passwordController,
                                  label: 'Password',
                                  hint: 'Enter your password',
                                  prefixIcon: Icons.lock_outline,
                                  obscureText: true,
                                  textInputAction: TextInputAction.done,
                                  enabled: !loading,
                                  onSubmitted: (_) {
                                    if (!loading) {
                                      _onLoginButtonPressed();
                                    }
                                  },
                                ),
                                SizedBox(height: tokens.spacing.xl),
                                FilledButton(
                                  onPressed: loading
                                      ? null
                                      : _onLoginButtonPressed,
                                  style: FilledButton.styleFrom(
                                    minimumSize: const Size.fromHeight(52),
                                  ),
                                  child: loading
                                      ? const SizedBox.square(
                                          dimension: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : const Text('Sign in'),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
