import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:piggy_flutter/blocs/auth/auth.dart';
import 'package:piggy_flutter/design_system/design_system.dart';
import 'package:piggy_flutter/widgets/auth_hero.dart';

class SplashPage extends StatelessWidget {
  static const String routeName = "/splash";

  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    final PiggyTokens tokens = PiggyTokens.of(context);
    return Scaffold(
      backgroundColor: tokens.canvas,
      body: AuthBackdrop(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const AuthHero(),
              SizedBox(height: tokens.spacing.xl),
              BlocBuilder<AuthBloc, AuthState>(
                builder: (BuildContext context, AuthState state) {
                  if (state is AuthError) {
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        const Text('Unable to load your profile.'),
                        SizedBox(height: tokens.spacing.s),
                        const Text('Check your connection and try again.'),
                        SizedBox(height: tokens.spacing.l),
                        PiggyButton(
                          onPressed: () =>
                              context.read<AuthBloc>().add(RetryAuth()),
                          child: const Text('Retry'),
                        ),
                      ],
                    );
                  }
                  return const SizedBox.square(
                    dimension: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
