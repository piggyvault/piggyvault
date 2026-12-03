import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:piggy_flutter/blocs/account_form/bloc.dart';
import 'package:piggy_flutter/blocs/account_types/bloc.dart';
import 'package:piggy_flutter/blocs/accounts/accounts.dart';
import 'package:piggy_flutter/blocs/currencies/bloc.dart';
import 'package:piggy_flutter/design_system/design_system.dart';
import 'package:piggy_flutter/models/models.dart';
import 'package:piggy_flutter/repositories/repositories.dart';
import 'package:piggy_flutter/utils/common.dart';
import 'package:piggy_flutter/utils/uidata.dart';

/// Creates or edits an account: name, currency, type and (when editing)
/// the archived flag.
///
/// Pops with [DismissDialogAction.save] once the account was saved.
class AccountFormScreen extends StatefulWidget {
  const AccountFormScreen({super.key, this.title, this.account});

  final String? title;
  final Account? account;

  @override
  State<AccountFormScreen> createState() => _AccountFormScreenState();
}

class _AccountFormScreenState extends State<AccountFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  bool _formWasEdited = false;
  bool _saving = false;

  late AccountFormModel _model = AccountFormModel(
    id: widget.account?.id,
    isArchived: false,
  );
  late final TextEditingController _nameFieldController = TextEditingController(
    text: widget.account?.name,
  );

  late final AccountFormBloc _accountFormBloc = AccountFormBloc(
    accountsBloc: BlocProvider.of<AccountsBloc>(context),
    accountRepository: RepositoryProvider.of<AccountRepository>(context),
  );
  late final CurrenciesBloc _currenciesBloc = CurrenciesBloc(
    accountRepository: RepositoryProvider.of<AccountRepository>(context),
  );
  late final AccountTypesBloc _accountTypesBloc = AccountTypesBloc(
    accountRepository: RepositoryProvider.of<AccountRepository>(context),
  );

  @override
  void initState() {
    super.initState();
    _accountFormBloc.add(AccountFormLoad(accountId: widget.account?.id));
    _currenciesBloc.add(LoadCurrencies());
    _accountTypesBloc.add(AccountTypesLoad());
  }

  @override
  void dispose() {
    _nameFieldController.dispose();
    unawaited(_accountFormBloc.close());
    unawaited(_currenciesBloc.close());
    unawaited(_accountTypesBloc.close());
    super.dispose();
  }

  void _edited(VoidCallback change) {
    setState(() {
      change();
      _formWasEdited = true;
    });
  }

  void _onFormState(BuildContext context, AccountFormState state) {
    if (state is AccountFormLoaded && state.account != null) {
      setState(() => _model = state.account!);
    } else if (state is AccountFormSaved) {
      setState(() => _saving = false);
      PiggyToast.show(
        context,
        message: UIData.success,
        type: PiggyToastType.success,
      );
      // Bypasses the PopScope: the edits were saved.
      Navigator.of(context).pop(DismissDialogAction.save);
    } else if (state is AccountFormError) {
      final bool wasSaving = _saving;
      setState(() => _saving = false);
      PiggyToast.show(
        context,
        message: wasSaving
            ? 'The account could not be saved'
            : 'The account could not be loaded',
        type: PiggyToastType.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final PiggyTokens tokens = PiggyTokens.of(context);
    final ThemeData theme = Theme.of(context);
    return BlocListener<AccountFormBloc, AccountFormState>(
      bloc: _accountFormBloc,
      listener: _onFormState,
      child: PopScope<Object?>(
        canPop: !_formWasEdited || _saving,
        onPopInvokedWithResult: (bool didPop, Object? result) async {
          if (didPop) {
            return;
          }
          final NavigatorState navigator = Navigator.of(context);
          if (await _confirmDiscard()) {
            navigator.pop(DismissDialogAction.discard);
          }
        },
        child: Scaffold(
          backgroundColor: tokens.canvas,
          appBar: AppBar(
            title: Text(widget.title ?? 'Account'),
            backgroundColor: Colors.transparent,
            surfaceTintColor: Colors.transparent,
          ),
          body: SafeArea(
            top: false,
            child: Form(
              key: _formKey,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              child: ListView(
                padding: EdgeInsets.all(tokens.spacing.l),
                children: <Widget>[
                  PiggyCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        PiggyTextField(
                          controller: _nameFieldController,
                          label: 'Account name',
                          prefixIcon: Icons.account_balance_wallet_outlined,
                          textInputAction: TextInputAction.next,
                          onChanged: (_) {
                            if (!_formWasEdited) {
                              setState(() => _formWasEdited = true);
                            }
                          },
                          validator: (String? value) =>
                              (value == null || value.trim().isEmpty)
                              ? 'Account name is required.'
                              : null,
                        ),
                        SizedBox(height: tokens.spacing.l),
                        _currencyField(),
                        SizedBox(height: tokens.spacing.l),
                        _typeField(),
                      ],
                    ),
                  ),
                  if (_model.id != null) ...<Widget>[
                    SizedBox(height: tokens.spacing.l),
                    PiggyCard(
                      padding: EdgeInsets.zero,
                      child: CheckboxListTile(
                        title: const Text('Archived'),
                        value: _model.isArchived,
                        secondary: const Icon(Icons.archive),
                        subtitle: const Text('Freeze this account.'),
                        controlAffinity: ListTileControlAffinity.leading,
                        onChanged: (bool? value) =>
                            _edited(() => _model.isArchived = value ?? false),
                      ),
                    ),
                  ],
                  SizedBox(height: tokens.spacing.xl),
                  FilledButton(
                    onPressed: _saving ? null : _onSave,
                    style: FilledButton.styleFrom(
                      padding: EdgeInsets.all(tokens.spacing.l),
                    ),
                    child: _saving
                        ? const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Save'),
                  ),
                  SizedBox(height: tokens.spacing.l),
                  Text(
                    '* all fields are mandatory',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _currencyField() {
    return BlocBuilder<CurrenciesBloc, CurrenciesState>(
      bloc: _currenciesBloc,
      builder: (BuildContext context, CurrenciesState state) {
        if (state is! CurrenciesLoaded) {
          return const LinearProgressIndicator();
        }
        return PiggyDropdown<Currency>(
          label: 'Currency',
          hint: 'Choose a currency',
          items: state.currencies,
          itemLabel: (Currency currency) => currency.name ?? '',
          value: state.currencies
              .where((Currency c) => c.id == _model.currencyId)
              .firstOrNull,
          validator: (Currency? value) =>
              value == null ? 'Currency is required.' : null,
          onChanged: (Currency? value) =>
              _edited(() => _model.currencyId = value?.id),
        );
      },
    );
  }

  Widget _typeField() {
    return BlocBuilder<AccountTypesBloc, AccountTypesState>(
      bloc: _accountTypesBloc,
      builder: (BuildContext context, AccountTypesState state) {
        if (state is! AccountTypesLoaded) {
          return const LinearProgressIndicator();
        }
        return PiggyDropdown<AccountType>(
          label: 'Type',
          hint: 'Choose an account type',
          items: state.accountTypes,
          itemLabel: (AccountType type) => type.name ?? '',
          value: state.accountTypes
              .where((AccountType t) => t.id == _model.accountTypeId)
              .firstOrNull,
          validator: (AccountType? value) =>
              value == null ? 'Account type is required.' : null,
          onChanged: (AccountType? value) =>
              _edited(() => _model.accountTypeId = value?.id),
        );
      },
    );
  }

  void _onSave() {
    _model.name = _nameFieldController.text;
    if (!_isValidAccount()) {
      return;
    }
    setState(() => _saving = true);
    _accountFormBloc.add(AccountFormSave(account: _model));
  }

  bool _isValidAccount() {
    final bool fieldsValid = _formKey.currentState?.validate() ?? false;
    final String? error = _model.currencyId == null
        ? 'Currency is required.'
        : _model.accountTypeId == null
        ? 'Account type is required.'
        : null;
    if (error != null) {
      PiggyToast.show(context, message: error, type: PiggyToastType.error);
      return false;
    }
    return fieldsValid;
  }

  Future<bool> _confirmDiscard() => PiggyConfirmDialog.show(
    context,
    title: 'Discard unsaved changes?',
    confirmLabel: 'Discard',
    destructive: true,
  );
}
