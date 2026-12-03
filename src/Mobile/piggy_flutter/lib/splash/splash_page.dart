import 'package:material_ui/material_ui.dart';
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
              const SizedBox.square(
                dimension: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
