import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:piggy_flutter/app/routes.dart';
import 'package:piggy_flutter/blocs/accounts/accounts.dart';
import 'package:piggy_flutter/blocs/auth/auth.dart';
import 'package:piggy_flutter/blocs/categories/categories.dart';
import 'package:piggy_flutter/blocs/settings/bloc.dart';
import 'package:piggy_flutter/design_system/design_system.dart';
import 'package:piggy_flutter/models/models.dart';
import 'package:piggy_flutter/repositories/repositories.dart';
import 'package:piggy_flutter/screens/settings/currency_settings_screen.dart';
import 'package:piggy_flutter/utils/uidata.dart';
import 'package:piggy_flutter/widgets/tab_page.dart';

/// The Profile tab: the signed-in user, navigation to secondary screens and
/// logout.
class UserScreen extends StatefulWidget {
  const UserScreen({super.key});

  @override
  State<UserScreen> createState() => UserScreenState();
}

class UserScreenState extends State<UserScreen> {
  /// Backs the Currency row and is handed to [CurrencySettingsScreen].
  late final SettingsBloc _settingsBloc;

  static final AuthAuthenticated _placeholderAuth = AuthAuthenticated(
    user: User(name: 'Full', surname: 'Name', emailAddress: 'name@example.com'),
    tenant: Tenant(name: 'Family', tenancyName: 'family'),
  );

  @override
  void initState() {
    super.initState();
    _settingsBloc = SettingsBloc(
      userRepository: RepositoryProvider.of<UserRepository>(context),
    );
  }

  @override
  void dispose() {
    unawaited(_settingsBloc.close());
    super.dispose();
  }

  void _reloadSettings() => _settingsBloc.add(LoadUserSettings());

  Future<void> _openSettings() async {
    await context.push(Routes.settings);
    // The default currency may have changed there.
    if (mounted) {
      _reloadSettings();
    }
  }

  void _openCurrency() {
    final SettingsState state = _settingsBloc.state;
    unawaited(
      Navigator.of(context, rootNavigator: true).push<void>(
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

  Future<void> _logout() async {
    final AuthBloc authBloc = context.read<AuthBloc>();
    final bool confirmed = await PiggyConfirmDialog.show(
      context,
      title: 'Log out?',
      message: 'You will need to sign in again to use Piggy.',
      confirmLabel: 'Log out',
      destructive: true,
    );
    if (confirmed) {
      authBloc.add(LoggedOut());
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthBloc, AuthState>(
      builder: (BuildContext context, AuthState state) {
        return PiggyScaffold(
          title: 'Profile',
          slivers: <Widget>[..._body(context, state), const TabBottomSpacer()],
        );
      },
    );
  }

  List<Widget> _body(BuildContext context, AuthState state) {
    if (state is AuthUnauthenticated || state is FirstAccess) {
      return const <Widget>[
        SliverFillRemaining(
          hasScrollBody: false,
          child: PiggyEmptyState(
            title: 'Not signed in',
            message: 'Sign in to see your profile.',
            icon: Icons.person_off_outlined,
          ),
        ),
      ];
    }
    final List<Widget> sections = <Widget>[
      if (state is AuthAuthenticated)
        ProfileHeader(auth: state)
      else
        PiggySkeleton(child: ProfileHeader(auth: _placeholderAuth)),
      _navigationSection(),
      _accountSection(context),
    ];
    return <Widget>[
      SliverList.list(
        children: <Widget>[
          for (int index = 0; index < sections.length; index++)
            PiggyEntrance(index: index, child: sections[index]),
        ],
      ),
    ];
  }

  Widget _navigationSection() {
    return PiggySection(
      header: 'Manage',
      children: <Widget>[
        ProfileNavigationRow(
          icon: Icons.category,
          title: 'Categories',
          subtitle: 'Manage transaction categories',
          onTap: () => context.push(Routes.categories),
        ),
        ProfileNavigationRow(
          icon: Icons.insert_chart,
          title: UIData.reports,
          subtitle: 'See all available reports',
          onTap: () => context.push(Routes.reports),
        ),
        ProfileNavigationRow(
          icon: Icons.settings,
          title: UIData.settings,
          subtitle: 'Notifications and appearance',
          onTap: _openSettings,
        ),
        BlocBuilder<SettingsBloc, SettingsState>(
          bloc: _settingsBloc,
          builder: (BuildContext context, SettingsState state) {
            return ProfileNavigationRow(
              icon: Icons.currency_exchange,
              title: 'Currency',
              subtitle: switch (state) {
                SettingsLoaded() =>
                  'Default currency: ${state.settings.defaultCurrencyCode ?? '-'}',
                SettingsError() => 'The default currency could not be loaded',
                _ => 'Loading default currency…',
              },
              trailing: state is SettingsError
                  ? PiggyIconButton(
                      icon: const Icon(Icons.refresh),
                      tooltip: 'Retry',
                      onPressed: _reloadSettings,
                    )
                  : null,
              onTap: _openCurrency,
            );
          },
        ),
      ],
    );
  }

  Widget _accountSection(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return PiggySection(
      children: <Widget>[
        PiggyListTile(
          leading: Icon(Icons.logout, color: colors.error),
          title: Text('Log out', style: TextStyle(color: colors.error)),
          onTap: _logout,
        ),
      ],
    );
  }
}

/// The signed-in user's name, email and quick counts on a solid card.
class ProfileHeader extends StatelessWidget {
  const ProfileHeader({super.key, required this.auth});

  final AuthAuthenticated auth;

  @override
  Widget build(BuildContext context) {
    final PiggyTokens tokens = PiggyTokens.of(context);
    final ThemeData theme = Theme.of(context);
    final User? user = auth.user;
    final String name = <String?>[
      user?.name,
      user?.surname,
    ].whereType<String>().where((String part) => part.isNotEmpty).join(' ');
    final String initials = name.isEmpty
        ? '?'
        : name
              .split(' ')
              .take(2)
              .map((String part) => part.characters.first.toUpperCase())
              .join();

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: tokens.spacing.l,
        vertical: tokens.spacing.s,
      ),
      child: PiggyCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                ExcludeSemantics(
                  child: CircleAvatar(
                    radius: 28,
                    backgroundColor: theme.colorScheme.primaryContainer,
                    foregroundColor: theme.colorScheme.onPrimaryContainer,
                    child: Text(initials, style: theme.textTheme.titleMedium),
                  ),
                ),
                SizedBox(width: tokens.spacing.l),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        name.isEmpty ? (user?.userName ?? '') : name,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (user?.emailAddress != null)
                        Text(
                          user!.emailAddress!,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      if (auth.tenant?.tenancyName != null)
                        Text(
                          auth.tenant!.tenancyName!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: tokens.spacing.l),
            Row(
              children: <Widget>[
                Expanded(
                  child: BlocBuilder<AccountsBloc, AccountsState>(
                    builder: (BuildContext context, AccountsState state) =>
                        _ProfileStat(
                          value: state is AccountsLoaded
                              ? '${state.userAccounts?.length ?? 0}'
                              : '-',
                          label: 'Accounts',
                          onTap: () => context.go(Routes.accounts),
                        ),
                  ),
                ),
                Expanded(
                  child: BlocBuilder<CategoriesBloc, CategoriesState>(
                    builder: (BuildContext context, CategoriesState state) =>
                        _ProfileStat(
                          value: state is CategoriesLoaded
                              ? '${state.categories.length}'
                              : '-',
                          label: 'Categories',
                          onTap: () => context.push(Routes.categories),
                        ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileStat extends StatelessWidget {
  const _ProfileStat({
    required this.value,
    required this.label,
    required this.onTap,
  });

  final String value;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final PiggyTokens tokens = PiggyTokens.of(context);
    final ThemeData theme = Theme.of(context);
    return MergeSemantics(
      child: InkWell(
        onTap: onTap,
        borderRadius: tokens.radii.cardBorderRadius,
        child: Padding(
          padding: EdgeInsets.all(tokens.spacing.s),
          child: Column(
            children: <Widget>[
              Text(value, style: theme.textTheme.titleLarge),
              Text(
                label,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A Profile row that opens a secondary screen.
class ProfileNavigationRow extends StatelessWidget {
  const ProfileNavigationRow({
    super.key,
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return PiggyListTile(
      leading: Icon(icon, color: colors.primary),
      title: Text(title),
      subtitle: subtitle == null ? null : Text(subtitle!),
      trailing:
          trailing ?? Icon(Icons.chevron_right, color: colors.onSurfaceVariant),
      onTap: onTap,
    );
  }
}
