import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:piggy_flutter/blocs/currencies/bloc.dart';
import 'package:piggy_flutter/blocs/settings/bloc.dart';
import 'package:piggy_flutter/design_system/design_system.dart';
import 'package:piggy_flutter/models/models.dart';
import 'package:piggy_flutter/repositories/repositories.dart';

/// Picks the user's default currency; selecting one saves it through
/// [settingsBloc] and closes the screen.
class CurrencySettingsScreen extends StatefulWidget {
  const CurrencySettingsScreen({
    super.key,
    required this.selectedCurrencyCode,
    required this.settingsBloc,
  });

  final String? selectedCurrencyCode;
  final SettingsBloc? settingsBloc;

  @override
  State<CurrencySettingsScreen> createState() => _CurrencySettingsScreenState();
}

class _CurrencySettingsScreenState extends State<CurrencySettingsScreen> {
  late final CurrenciesBloc _currenciesBloc = CurrenciesBloc(
    accountRepository: RepositoryProvider.of<AccountRepository>(context),
  );

  static final List<Currency> _placeholderCurrencies = <Currency>[
    for (int index = 0; index < 6; index++)
      Currency.fromJson(<String, dynamic>{'name': 'Currency name'}),
  ];

  @override
  void initState() {
    super.initState();
    _currenciesBloc.add(LoadCurrencies());
  }

  @override
  void dispose() {
    unawaited(_currenciesBloc.close());
    super.dispose();
  }

  void _select(Currency currency) {
    if (currency.code != null) {
      widget.settingsBloc?.add(
        ChangeDefaultCurrency(currencyCode: currency.code!),
      );
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CurrenciesBloc, CurrenciesState>(
      bloc: _currenciesBloc,
      builder: (BuildContext context, CurrenciesState state) => PiggyScaffold(
        title: 'Default Currency',
        slivers: _body(context, state),
      ),
    );
  }

  List<Widget> _body(BuildContext context, CurrenciesState state) {
    if (state is CurrenciesError) {
      return <Widget>[
        SliverFillRemaining(
          hasScrollBody: false,
          child: PiggyErrorState(
            message: 'Currencies could not be loaded.',
            onRetry: () => _currenciesBloc.add(LoadCurrencies()),
          ),
        ),
      ];
    }
    final bool loaded = state is CurrenciesLoaded;
    final List<Currency> currencies = state is CurrenciesLoaded
        ? state.currencies
        : _placeholderCurrencies;
    final Widget section = PiggySection(
      header: 'Default Currency',
      footer:
          'This will be used for calculating sums when there are multiple '
          'currencies.',
      children: <Widget>[
        for (final Currency currency in currencies)
          _CurrencyTile(
            currency: currency,
            selected:
                loaded &&
                currency.code != null &&
                currency.code == widget.selectedCurrencyCode,
            onTap: loaded ? () => _select(currency) : null,
          ),
      ],
    );
    return <Widget>[
      SliverToBoxAdapter(
        child: loaded
            ? PiggyEntrance(child: section)
            : PiggySkeleton(child: section),
      ),
    ];
  }
}

class _CurrencyTile extends StatelessWidget {
  const _CurrencyTile({
    required this.currency,
    required this.selected,
    required this.onTap,
  });

  final Currency currency;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Semantics(
      selected: selected,
      child: PiggyListTile(
        title: Text(currency.name ?? ''),
        subtitle: currency.code == null ? null : Text(currency.code!),
        trailing: selected
            ? Icon(Icons.check, color: theme.colorScheme.primary)
            : null,
        onTap: onTap,
      ),
    );
  }
}
