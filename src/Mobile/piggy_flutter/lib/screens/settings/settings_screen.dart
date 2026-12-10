import 'dart:async';

import 'package:app_settings/app_settings.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:piggy_flutter/blocs/settings/bloc.dart';
import 'package:piggy_flutter/blocs/theme_mode/theme_mode.dart';
import 'package:piggy_flutter/design_system/design_system.dart';
import 'package:piggy_flutter/repositories/repositories.dart';
import 'package:piggy_flutter/screens/settings/currency_settings_screen.dart';

/// App settings: default currency, notifications and appearance.
class SettingsScreen extends StatefulWidget {
  /// Unused; kept so existing callers still compile.
  final AnimationController? animationController;

  const SettingsScreen({super.key, this.animationController});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

/// System / Light / Dark appearance selector backed by [ThemeModeCubit].
class ThemeModeSelector extends StatelessWidget {
  const ThemeModeSelector({super.key});

  @override
  Widget build(BuildContext context) {
    final PiggyTokens tokens = PiggyTokens.of(context);
    return PiggySection(
      header: 'Appearance',
      children: <Widget>[
        Padding(
          padding: EdgeInsets.all(tokens.spacing.m),
          child: BlocBuilder<ThemeModeCubit, ThemeMode>(
            builder: (BuildContext context, ThemeMode themeMode) {
              return PiggySegmentedControl<ThemeMode>(
                selected: themeMode,
                onChanged: (ThemeMode mode) =>
                    context.read<ThemeModeCubit>().set(mode),
                segments: const <PiggySegment<ThemeMode>>[
                  PiggySegment<ThemeMode>(
                    value: ThemeMode.system,
                    label: 'System',
                  ),
                  PiggySegment<ThemeMode>(
                    value: ThemeMode.light,
                    label: 'Light',
                  ),
                  PiggySegment<ThemeMode>(value: ThemeMode.dark, label: 'Dark'),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final SettingsBloc _settingsBloc;

  @override
  void initState() {
    super.initState();
    // Creating the bloc starts loading the user settings.
    _settingsBloc = SettingsBloc(
      userRepository: RepositoryProvider.of<UserRepository>(context),
    );
  }

  @override
  void dispose() {
    unawaited(_settingsBloc.close());
    super.dispose();
  }

  void _openCurrency(SettingsState state) {
    unawaited(
      Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (BuildContext context) => CurrencySettingsScreen(
            selectedCurrencyCode: state is SettingsLoaded
                ? state.settings.defaultCurrencyCode
                : null,
            settingsBloc: _settingsBloc,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PiggyScaffold(
      title: 'Settings',
      slivers: <Widget>[
        SliverList.list(
          children: <Widget>[
            PiggyEntrance(
              child: PiggySection(
                header: 'General',
                children: <Widget>[
                  BlocBuilder<SettingsBloc, SettingsState>(
                    bloc: _settingsBloc,
                    builder: (BuildContext context, SettingsState state) =>
                        PiggyListTile(
                          leading: const Icon(Icons.currency_exchange),
                          title: const Text('Default Currency'),
                          subtitle: Text(switch (state) {
                            SettingsLoaded() =>
                              state.settings.defaultCurrencyCode ?? '',
                            SettingsError() => 'Could not load',
                            _ => 'Loading…',
                          }),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => _openCurrency(state),
                        ),
                  ),
                  PiggyListTile(
                    leading: const Icon(Icons.notifications_outlined),
                    title: const Text('Notifications'),
                    subtitle: const Text('Manage'),
                    trailing: const Icon(Icons.open_in_new),
                    onTap: () => AppSettings.openAppSettings(),
                  ),
                ],
              ),
            ),
            const PiggyEntrance(index: 1, child: ThemeModeSelector()),
          ],
        ),
      ],
    );
  }
}
