import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:piggy_flutter/app/deep_links.dart';
import 'package:piggy_flutter/app/router.dart';
import 'package:piggy_flutter/app/routes.dart';
import 'package:piggy_flutter/blocs/auth/auth.dart';
import 'package:piggy_flutter/blocs/theme_mode/theme_mode.dart';
import 'package:piggy_flutter/design_system/design_system.dart';
import 'package:piggy_flutter/repositories/repositories.dart';
import 'package:piggy_flutter/utils/adaptive_layout.dart';

class App extends StatefulWidget {
  const App({
    super.key,
    required this.userRepository,
    required this.transactionRepository,
    required this.accountRepository,
    required this.reportRepository,
    this.deepLinks,
    this.initialLocation = Routes.splash,
  });

  final UserRepository userRepository;
  final TransactionRepository transactionRepository;
  final AccountRepository accountRepository;
  final ReportRepository reportRepository;

  /// Notification / share-intent handling; defaults to the platform-backed
  /// [DeepLinks]. Attached once the user is authenticated.
  final DeepLinks? deepLinks;

  final String initialLocation;

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  late final AuthBloc _authBloc;
  late final AuthRefreshListenable _authRefresh;
  late final GoRouter _router;
  late final DeepLinks _deepLinks;
  StreamSubscription<AuthState>? _authSubscription;

  @override
  void initState() {
    super.initState();
    _authBloc = BlocProvider.of<AuthBloc>(context);
    _authRefresh = AuthRefreshListenable(_authBloc.stream);
    _router = createAppRouter(
      authBloc: _authBloc,
      refreshListenable: _authRefresh,
      initialLocation: widget.initialLocation,
    );
    _deepLinks = widget.deepLinks ?? DeepLinks();

    _onAuthState(_authBloc.state);
    _authSubscription = _authBloc.stream.listen(_onAuthState);
  }

  void _onAuthState(AuthState state) {
    if (state is! AuthAuthenticated || _deepLinks.isAttached) {
      return;
    }
    // Let the redirect to the shell settle before handling pending links.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(_deepLinks.attach(_router));
      }
    });
  }

  @override
  void dispose() {
    unawaited(_authSubscription?.cancel());
    _router.dispose();
    _authRefresh.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<TransactionRepository>(
          create: (BuildContext context) => widget.transactionRepository,
        ),
        RepositoryProvider<AccountRepository>(
          create: (BuildContext context) => widget.accountRepository,
        ),
        RepositoryProvider<UserRepository>(
          create: (BuildContext context) => widget.userRepository,
        ),
        RepositoryProvider<ReportRepository>(
          create: (BuildContext context) => widget.reportRepository,
        ),
      ],
      child: BlocBuilder<ThemeModeCubit, ThemeMode>(
        builder: (BuildContext context, ThemeMode themeMode) =>
            MaterialApp.router(
              title: 'Piggy',
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              theme: PiggyTheme.light(),
              darkTheme: PiggyTheme.dark(),
              themeMode: themeMode,
              routerConfig: _router,
              builder: (BuildContext context, Widget? child) {
                final ThemeData theme = Theme.of(context);
                final bool isDark = theme.brightness == Brightness.dark;
                final Widget routeContent = child ?? const SizedBox.shrink();
                final Color canvas = PiggyTokens.of(context).canvas;
                final Widget appContent =
                    AdaptiveLayout.hasSideStripInset(context)
                    ? PiggyNavigationShell(
                        child: AdaptiveFrame(
                          backgroundColor: canvas,
                          child: routeContent,
                        ),
                      )
                    : AdaptiveFrame(
                        backgroundColor: canvas,
                        child: PiggyNavigationShell(child: routeContent),
                      );

                return PiggyDesignScope(
                  child: AnnotatedRegion<SystemUiOverlayStyle>(
                    value: SystemUiOverlayStyle(
                      statusBarColor: Colors.transparent,
                      statusBarIconBrightness: isDark
                          ? Brightness.light
                          : Brightness.dark,
                      statusBarBrightness: isDark
                          ? Brightness.dark
                          : Brightness.light,
                      systemNavigationBarColor: theme.scaffoldBackgroundColor,
                      systemNavigationBarDividerColor: theme.dividerColor,
                      systemNavigationBarIconBrightness: isDark
                          ? Brightness.light
                          : Brightness.dark,
                    ),
                    child: appContent,
                  ),
                );
              },
            ),
      ),
    );
  }
}
