import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:piggy_flutter/blocs/accounts/accounts.dart';
import 'package:piggy_flutter/blocs/categories/categories_bloc.dart';
import 'package:piggy_flutter/blocs/categories/categories_state.dart';
import 'package:piggy_flutter/blocs/transaction/transaction.dart';
import 'package:piggy_flutter/design_system/design_system.dart';
import 'package:piggy_flutter/models/models.dart';
import 'package:piggy_flutter/services/transaction_service.dart';
import 'package:piggy_flutter/utils/common.dart';
import 'package:piggy_flutter/utils/uidata.dart';
import 'package:piggy_flutter/widgets/amount_calculator_sheet.dart';
import 'package:piggy_flutter/widgets/date_time_picker.dart';

PageRoute<T> transactionFormRoute<T>({
  required WidgetBuilder builder,
  RouteSettings? settings,
}) => PageRouteBuilder<T>(
  settings: settings,
  fullscreenDialog: true,
  pageBuilder: (context, animation, secondaryAnimation) => builder(context),
  transitionDuration: const Duration(milliseconds: 240),
  reverseTransitionDuration: const Duration(milliseconds: 200),
  transitionsBuilder: (context, animation, secondaryAnimation, child) {
    final curvedAnimation = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );

    return FadeTransition(
      opacity: curvedAnimation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.035),
          end: Offset.zero,
        ).animate(curvedAnimation),
        child: child,
      ),
    );
  },
);

/// A [Page] that presents [child] with the [transactionFormRoute] transition,
/// for use with declarative (router) navigation.
class TransactionFormRoutePage<T> extends Page<T> {
  const TransactionFormRoutePage({
    required this.child,
    super.key,
    super.name,
    super.arguments,
    super.restorationId,
  });

  final Widget child;

  @override
  Route<T> createRoute(BuildContext context) =>
      transactionFormRoute<T>(settings: this, builder: (_) => child);
}

/// Adds, edits or copies a transaction, or records a transfer.
///
/// Pops with [DismissDialogAction.save] once the transaction was saved.
class TransactionFormPage extends StatefulWidget {
  const TransactionFormPage({
    super.key,
    required this.transactionsBloc,
    this.title,
    this.account,
    this.transaction,
    this.isCopy = false,
    this.description,
  });

  final TransactionBloc transactionsBloc;
  final Account? account;
  final Transaction? transaction;
  final String? title;
  final bool isCopy;

  /// Prefills the description (e.g. from `/transactions/new?description=`).
  final String? description;

  @override
  TransactionFormPageState createState() => TransactionFormPageState();
}

class TransactionFormPageState extends State<TransactionFormPage> {
  TransactionEditDto? transactionEditDto = TransactionEditDto();
  late final TextEditingController _descriptionFieldController =
      TextEditingController(
        text: widget.transaction == null ? widget.description : null,
      );

  Account? _account, _toAccount;
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  bool _formWasEdited = false;
  bool _saving = false;
  bool _showReceivingAmount = false;
  bool _hasAmount = false;
  String? _toAccountId;
  DateTime _transactionDate = DateTime.now();
  TimeOfDay? _transactionTime;
  String _transactionType = UIData.transactionTypeExpense;
  double _amount = 0;
  double _receivingAmount = 0;

  final TransactionService _transactionService = TransactionService();
  Object redrawAmountObject = Object();
  Object redrawReceivingAmountObject = Object();

  static const List<PiggySegment<String>> _transactionTypeSegments =
      <PiggySegment<String>>[
        PiggySegment<String>(
          value: UIData.transactionTypeExpense,
          label: UIData.transactionTypeExpense,
        ),
        PiggySegment<String>(
          value: UIData.transactionTypeIncome,
          label: UIData.transactionTypeIncome,
        ),
        PiggySegment<String>(
          value: UIData.transactionTypeTransfer,
          label: UIData.transactionTypeTransfer,
        ),
      ];

  @override
  void initState() {
    super.initState();

    _transactionTime = TimeOfDay(
      hour: _transactionDate.hour,
      minute: _transactionDate.minute,
    );

    if (widget.account != null) {
      _account = widget.account;
      transactionEditDto!.accountId = _account!.id;
    }

    if (widget.transaction != null) {
      _transactionService.getTransactionForEdit(widget.transaction!.id).then((
        result,
      ) {
        if (!mounted) return;
        setState(() {
          transactionEditDto = result;

          _amount = transactionEditDto!.amount!;
          _hasAmount = true;
          redrawAmountObject = Object(); // fix to show amount in case of edit

          if (widget.isCopy) {
            transactionEditDto!.id = null;
          } else {
            _transactionDate = DateTime.parse(
              transactionEditDto!.transactionTime!,
            );
            _transactionTime = TimeOfDay(
              hour: _transactionDate.hour,
              minute: _transactionDate.minute,
            );
          }

          _transactionType = transactionEditDto!.amount! > 0
              ? UIData.transactionTypeIncome
              : UIData.transactionTypeExpense;

          _descriptionFieldController.text =
              transactionEditDto!.description ?? '';
        });
      });
    }
  }

  @override
  void dispose() {
    _descriptionFieldController.dispose();
    super.dispose();
  }

  PiggyAmountType get _amountType => switch (_transactionType) {
    UIData.transactionTypeIncome => PiggyAmountType.income,
    UIData.transactionTypeTransfer => PiggyAmountType.transfer,
    _ => PiggyAmountType.expense,
  };

  void _markEdited() {
    if (!_formWasEdited) {
      setState(() => _formWasEdited = true);
    }
  }

  String get _saveSuccessMessage {
    if (_transactionType == UIData.transactionTypeTransfer) {
      return 'Transfer completed';
    }
    if (widget.transaction != null && !widget.isCopy) {
      return 'Transaction updated';
    }
    return 'Transaction added';
  }

  void _onTransactionState(BuildContext context, TransactionState state) {
    if (state is TransactionSaved) {
      setState(() => _saving = false);
      PiggyToast.show(
        context,
        message: _saveSuccessMessage,
        type: PiggyToastType.success,
      );
      // Bypasses the PopScope: the transaction was saved.
      Navigator.of(context).pop(DismissDialogAction.save);
    } else if (state is SaveTransactionError) {
      setState(() => _saving = false);
      PiggyToast.show(
        context,
        message: 'The transaction could not be saved',
        type: PiggyToastType.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final PiggyTokens tokens = PiggyTokens.of(context);
    final ThemeData theme = Theme.of(context);
    final TextStyle? amountStyle = theme.textTheme.titleMedium?.copyWith(
      color: PiggyAmountText.colorFor(context, _amountType),
      fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
    );
    final TextStyle? toAmountStyle = theme.textTheme.titleMedium?.copyWith(
      color: tokens.income,
    );

    final title =
        widget.title ??
        (widget.transaction == null ? 'Add transaction' : 'Edit transaction');

    return BlocListener<TransactionBloc, TransactionState>(
      bloc: widget.transactionsBloc,
      listenWhen: (_, _) => _saving,
      listener: _onTransactionState,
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
            title: Text(title),
            backgroundColor: Colors.transparent,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            scrolledUnderElevation: 0,
          ),
          body: SafeArea(
            top: false,
            child: Form(
              key: _formKey,
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  tokens.spacing.l,
                  tokens.spacing.s,
                  tokens.spacing.l,
                  tokens.spacing.xl,
                ),
                children: [
                  PiggySegmentedControl<String>(
                    segments: _transactionTypeSegments,
                    selected: _transactionType,
                    onChanged: (String value) {
                      setState(() => _transactionType = value);
                      _manageTransferView();
                    },
                  ),
                  SizedBox(height: tokens.spacing.l),
                  PiggyCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextFormField(
                          key: ValueKey<Object>(redrawAmountObject),
                          initialValue: _hasAmount ? formatAmount(_amount) : '',
                          validator: _validateAmount,
                          style: amountStyle,
                          readOnly: true,
                          showCursor: false,
                          onTap: _openAmountCalculator,
                          decoration: InputDecoration(
                            labelText: 'Amount',
                            hintText: 'Tap to enter amount',
                            hintStyle: amountStyle?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                            prefixText: _account?.currencySymbol,
                            prefixStyle: amountStyle,
                            suffixText: _account?.currencyCode,
                            suffixStyle: amountStyle,
                            suffixIcon: PiggyIconButton(
                              tooltip: 'Open calculator',
                              onPressed: _openAmountCalculator,
                              icon: const Icon(Icons.calculate_outlined),
                            ),
                          ),
                        ),
                        SizedBox(height: tokens.spacing.m),
                        _accountField(),
                      ],
                    ),
                  ),
                  SizedBox(height: tokens.spacing.m),
                  PiggyCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _categoryField(),
                        SizedBox(height: tokens.spacing.m),
                        PiggyTextField(
                          controller: _descriptionFieldController,
                          label: 'Description',
                          hint: 'Tell us about the transaction',
                          minLines: 1,
                          maxLines: 3,
                          keyboardType: TextInputType.multiline,
                          textCapitalization: TextCapitalization.sentences,
                          validator: _validateDescription,
                          onChanged: (_) => _markEdited(),
                        ),
                        SizedBox(height: tokens.spacing.m),
                        DateTimePicker(
                          labelText: 'Date',
                          selectedDate: _transactionDate,
                          selectedTime: _transactionTime,
                          selectDate: (DateTime date) {
                            setState(() {
                              _transactionDate = date;
                              _formWasEdited = true;
                            });
                          },
                          selectTime: (TimeOfDay time) {
                            setState(() {
                              _transactionTime = time;
                              _formWasEdited = true;
                            });
                          },
                        ),
                        if (_transactionType ==
                            UIData.transactionTypeTransfer) ...[
                          SizedBox(height: tokens.spacing.m),
                          _accountField(isToAccount: true),
                        ],
                        if (_showReceivingAmount) ...[
                          SizedBox(height: tokens.spacing.m),
                          PiggyTextField(
                            key: ValueKey<Object>(redrawReceivingAmountObject),
                            initialValue: _receivingAmount.toString(),
                            label: 'Converted Amount',
                            validator: _validateAmount,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                              signed: true,
                            ),
                            style: toAmountStyle,
                            prefixText: _toAccount?.currencySymbol,
                            suffixText: _toAccount?.currencyCode,
                            onChanged: (value) {
                              _receivingAmount =
                                  double.tryParse(value) ?? _receivingAmount;
                              _markEdited();
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          bottomNavigationBar: AnimatedPadding(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            padding: EdgeInsets.only(
              bottom: MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  tokens.spacing.l,
                  tokens.spacing.s,
                  tokens.spacing.l,
                  tokens.spacing.m,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    PiggyButton(
                      key: const ValueKey<String>('transaction-save'),
                      onPressed: _saving ? null : onSave,
                      label: 'Save transaction',
                      expand: true,
                      icon: _saving
                          ? const SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.check),
                      child: const Text('Save transaction'),
                    ),
                    SizedBox(height: tokens.spacing.m),
                    Text(
                      '* all fields are mandatory',
                      textAlign: TextAlign.center,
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
      ),
    );
  }

  Future<bool> _confirmDiscard() => PiggyConfirmDialog.show(
    context,
    title: 'Discard unsaved changes?',
    confirmLabel: 'Discard',
    destructive: true,
  );

  Widget _categoryField() => BlocBuilder<CategoriesBloc, CategoriesState>(
    builder: (context, state) {
      if (state is! CategoriesLoaded) {
        return const LinearProgressIndicator();
      }
      final Category? selectedCategory = state.categories
          .where((Category c) => c.id == transactionEditDto!.categoryId)
          .firstOrNull;
      final ThemeData theme = Theme.of(context);

      return FormField<Category>(
        key: ValueKey<Category?>(selectedCategory),
        initialValue: selectedCategory,
        validator: (Category? value) =>
            value == null ? 'Category is required.' : null,
        builder: (FormFieldState<Category> field) => InputDecorator(
          isEmpty: field.value == null,
          decoration: InputDecoration(
            labelText: 'Category',
            floatingLabelBehavior: FloatingLabelBehavior.always,
            errorText: field.errorText,
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(
              PiggyTokens.of(context).radii.card,
            ),
            onTap: () async {
              final Category? category = await PiggySheet.show<Category>(
                context: context,
                title: 'Choose a category',
                isExpanded: true,
                builder: (BuildContext context) => _CategoryPicker(
                  categories: state.categories,
                  selectedCategoryId: field.value?.id,
                ),
              );
              if (!mounted || category == null) return;
              field.didChange(category);
              setState(() {
                transactionEditDto!.categoryId = category.id;
                _formWasEdited = true;
              });
            },
            child: Row(
              children: <Widget>[
                if (field.value != null) ...<Widget>[
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      getIconOrDefault(field.value!.icon),
                      size: 19,
                      color: theme.colorScheme.onPrimaryContainer,
                    ),
                  ),
                  SizedBox(width: PiggyTokens.of(context).spacing.m),
                ],
                Expanded(
                  child: Text(
                    field.value?.name ?? 'Select a category',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: field.value == null
                          ? theme.colorScheme.onSurfaceVariant
                          : theme.colorScheme.onSurface,
                    ),
                  ),
                ),
                Icon(
                  Icons.keyboard_arrow_down,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      );
    },
  );

  Widget _accountField({bool isToAccount = false}) {
    return BlocBuilder<AccountsBloc, AccountsState>(
      builder: (context, state) {
        if (state is! AccountsLoaded) {
          return const LinearProgressIndicator();
        }
        final List<Account> accounts = state.userAccounts ?? const <Account>[];
        final ThemeData theme = Theme.of(context);
        if (!isToAccount && transactionEditDto?.accountId != null) {
          _account =
              accounts
                  .where((a) => a.id == transactionEditDto!.accountId)
                  .firstOrNull ??
              _account;
        }
        final String? selectedId = isToAccount
            ? _toAccountId
            : transactionEditDto!.accountId;
        return PiggyDropdown<Account>(
          label: isToAccount ? 'To Account' : 'Account',
          hint: 'Choose an account',
          items: accounts.where((a) => a.isArchived == false).toList(),
          itemLabel: (Account account) => account.name ?? '',
          itemLeading: (Account _) => Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              Icons.account_balance_wallet_outlined,
              color: theme.colorScheme.onPrimaryContainer,
              size: 20,
            ),
          ),
          itemSubtitle: (Account account) =>
              '${account.accountType ?? 'Account'} · '
              '${account.currencySymbol ?? ''}${account.currentBalance.toMoney()} '
              '${account.currencyCode ?? ''}',
          searchHint: 'Search accounts',
          value: accounts.where((a) => a.id == selectedId).firstOrNull,
          validator: (Account? value) => value != null
              ? null
              : isToAccount
              ? 'Please select receiving account.'
              : 'Account is required.',
          onChanged: (Account? value) {
            setState(() {
              _formWasEdited = true;
              if (isToAccount) {
                _toAccountId = value?.id;
                _toAccount = value;
              } else {
                transactionEditDto!.accountId = value?.id;
                _account = value;
              }
            });
            _manageTransferView();
          },
        );
      },
    );
  }

  void _showError(String message) =>
      PiggyToast.show(context, message: message, type: PiggyToastType.error);

  void onSave() {
    final FormState form = _formKey.currentState!;

    if (!form.validate()) {
      _showError('Please fix the errors before submitting.');
      return;
    }
    if (!_isValidAccount() || !_isValidCategory()) {
      return;
    }

    double amount = _amount;
    final String transactionTime = DateTime(
      _transactionDate.year,
      _transactionDate.month,
      _transactionDate.day,
      _transactionTime!.hour,
      _transactionTime!.minute,
    ).toString();

    if (_transactionType == UIData.transactionTypeTransfer) {
      if (!_isValidToAccount()) {
        return;
      }
      final double toAmount = _showReceivingAmount ? _receivingAmount : amount;
      setState(() => _saving = true);
      widget.transactionsBloc.add(
        DoTransfer(
          transferInput: TransferInput(
            transactionEditDto!.id,
            _descriptionFieldController.text,
            transactionEditDto!.accountId,
            transactionTime,
            amount,
            transactionEditDto!.categoryId,
            toAmount,
            _toAccountId,
          ),
        ),
      );
    } else {
      if (_transactionType == UIData.transactionTypeExpense && amount > 0) {
        amount *= -1;
      }
      if (_transactionType == UIData.transactionTypeIncome && amount < 0) {
        amount *= -1;
      }

      transactionEditDto!.description = _descriptionFieldController.text;
      transactionEditDto!.transactionTime = transactionTime;
      transactionEditDto!.amount = amount;
      setState(() => _saving = true);
      widget.transactionsBloc.add(
        SaveTransaction(transactionEditDto: transactionEditDto!),
      );
    }
  }

  void _manageTransferView() {
    final bool showReceivingAmount =
        _transactionType == UIData.transactionTypeTransfer &&
        _account != null &&
        _toAccount != null &&
        // A converted amount is needed only across currencies.
        _account!.currencyCode != _toAccount!.currencyCode;
    if (showReceivingAmount != _showReceivingAmount) {
      setState(() => _showReceivingAmount = showReceivingAmount);
    }
  }

  String? _validateAmount(String? value) {
    if (value == null || value.isEmpty) return 'Amount is required.';
    return null;
  }

  Future<void> _openAmountCalculator() async {
    final amount = await showAmountCalculator(
      context,
      initialAmount: _hasAmount ? _amount : null,
      currencySymbol: _account?.currencySymbol,
    );
    if (amount == null || !mounted) return;
    setState(() {
      _amount = amount;
      _hasAmount = true;
      _formWasEdited = true;
      redrawAmountObject = Object();
    });
  }

  bool _isValidCategory() {
    if (transactionEditDto!.categoryId == null) {
      _showError('Category is required.');
      return false;
    }
    return true;
  }

  bool _isValidAccount() {
    if (transactionEditDto!.accountId == null) {
      _showError('Account is required.');
      return false;
    }
    return true;
  }

  bool _isValidToAccount() {
    if (_toAccount == null) {
      _showError('Please select receiving account.');
      return false;
    }
    return true;
  }

  String? _validateDescription(String? value) {
    if (value == null || value.isEmpty) return 'Description is required.';
    return null;
  }
}

class _CategoryPicker extends StatefulWidget {
  const _CategoryPicker({
    required this.categories,
    required this.selectedCategoryId,
  });

  final List<Category> categories;
  final String? selectedCategoryId;

  @override
  State<_CategoryPicker> createState() => _CategoryPickerState();
}

class _CategoryPickerState extends State<_CategoryPicker> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final PiggyTokens tokens = PiggyTokens.of(context);
    final List<Category> categories =
        widget.categories.where((category) {
          return (category.name ?? '').toLowerCase().contains(_query);
        }).toList()..sort(
          (Category first, Category second) => (first.name ?? '')
              .toLowerCase()
              .compareTo((second.name ?? '').toLowerCase()),
        );

    return Column(
      children: <Widget>[
        PiggySearchBar(
          placeholder: 'Search categories',
          onChanged: (String query) =>
              setState(() => _query = query.trim().toLowerCase()),
        ),
        SizedBox(height: tokens.spacing.s),
        Expanded(
          child: categories.isEmpty
              ? Center(
                  child: Text(
                    widget.categories.isEmpty
                        ? 'No categories available.'
                        : 'No categories match your search.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                )
              : ListView.separated(
                  padding: EdgeInsets.zero,
                  itemCount: categories.length,
                  separatorBuilder: (_, _) =>
                      SizedBox(height: tokens.spacing.xs),
                  itemBuilder: (BuildContext context, int index) {
                    final Category category = categories[index];
                    final bool isSelected =
                        category.id == widget.selectedCategoryId;
                    return ListTile(
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: tokens.spacing.s,
                      ),
                      leading: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          getIconOrDefault(category.icon),
                          color: theme.colorScheme.onPrimaryContainer,
                          size: 20,
                        ),
                      ),
                      title: Text(category.name ?? ''),
                      selected: isSelected,
                      trailing: isSelected
                          ? Icon(
                              Icons.check_circle,
                              color: theme.colorScheme.primary,
                            )
                          : null,
                      onTap: () => Navigator.of(context).pop(category),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
