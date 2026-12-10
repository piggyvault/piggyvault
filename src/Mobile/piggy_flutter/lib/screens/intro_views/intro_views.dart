import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:piggy_flutter/blocs/auth/auth.dart';
import 'package:piggy_flutter/intro_views/Models/page_view_model.dart';
import 'package:piggy_flutter/intro_views/intro_views_flutter.dart';
import 'package:piggy_flutter/utils/uidata.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> setAccess() async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setBool(UIData.firstAccess, false);
}

class IntroViews extends StatelessWidget {
  const IntroViews({super.key});

  /// The intro pages, colored from the ambient theme.
  static List<PageViewModel> pages(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final TextStyle textStyle = TextStyle(
      fontFamily: 'MyFont',
      color: colors.onPrimary,
    );
    return [
      PageViewModel(
        pageColor: colors.primary,
        bubble: Image.asset('assets/air-hostess.png'),
        body: const Text(
          'If you want to know new places, your savings are the best way to achieve this goal.',
        ),
        title: const Text('Travel more'),
        titleTextStyle: textStyle,
        bodyTextStyle: textStyle,
        mainImage: Image.asset(
          'assets/airplane.png',
          height: 285.0,
          width: 285.0,
          alignment: Alignment.center,
        ),
      ),
      PageViewModel(
        pageColor: colors.tertiary,
        body: const Text(
          'Stay in comfort, enjoy your savings on beautiful hotels',
        ),
        title: const Text('Hotels'),
        mainImage: Image.asset(
          'assets/hotel.png',
          height: 285.0,
          width: 285.0,
          alignment: Alignment.center,
        ),
        titleTextStyle: textStyle,
        bodyTextStyle: textStyle,
      ),
      PageViewModel(
        pageColor: colors.secondary,
        body: const Text(
          'Travel without worrying about how much the taxi will be',
        ),
        title: const Text('Cabs'),
        mainImage: Image.asset(
          'assets/taxi.png',
          height: 285.0,
          width: 285.0,
          alignment: Alignment.center,
        ),
        titleTextStyle: textStyle,
        bodyTextStyle: textStyle,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    setAccess();

    return IntroViewsFlutter(
      pages(context),
      showNextButton: true,
      showBackButton: true,
      onTapDoneButton: () {
        BlocProvider.of<AuthBloc>(context).add(AppStarted());
      },
      pageButtonTextStyles: Theme.of(context).textTheme.titleMedium?.copyWith(
        color: Theme.of(context).colorScheme.onPrimary,
        fontSize: 18.0,
      ),
    );
  }
}
