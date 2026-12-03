import 'dart:convert';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_iconpicker/flutter_iconpicker.dart';
import 'package:flutter_iconpicker/Models/configuration.dart';
import 'package:material_ui/material_ui.dart';
import 'package:piggy_flutter/blocs/categories/categories.dart';
import 'package:piggy_flutter/design_system/design_system.dart';
import 'package:piggy_flutter/models/category.dart';
import 'package:piggy_flutter/utils/common.dart';
import 'package:piggy_flutter/utils/font_awesome_icon_catalog.dart';
import 'package:piggy_flutter/utils/uidata.dart';

/// Creates or edits a category: a FontAwesome icon and a name.
///
/// Pops with [DismissDialogAction.save] once the category was saved.
class CategoryFormPage extends StatefulWidget {
  const CategoryFormPage({
    this.category,
    super.key,
    required this.title,
    required this.categoriesBloc,
  });

  final Category? category;
  final CategoriesBloc categoriesBloc;
  final String title;

  @override
  CategoryFormPageState createState() => CategoryFormPageState();
}

class CategoryFormPageState extends State<CategoryFormPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  bool _formWasEdited = false;
  bool _saving = false;

  late final TextEditingController _categoryNameFieldController =
      TextEditingController(text: widget.category?.name);

  late IconPickerIcon? _icon = getCategoryIconOrDefault(widget.category?.icon);

  Future<void> _pickIcon() async {
    final IconPickerIcon? icon = await showIconPicker(
      context,
      configuration: SinglePickerConfiguration(
        iconPackModes: [IconPack.custom],
        customIconPack: fontAwesomeIcons,
      ),
    );

    if (icon != null) {
      setState(() {
        _icon = icon;
        _formWasEdited = true;
      });
    }
  }

  @override
  void dispose() {
    _categoryNameFieldController.dispose();
    super.dispose();
  }

  void _onCategoriesState(BuildContext context, CategoriesState state) {
    if (state is CategorySaveFailure) {
      setState(() => _saving = false);
      PiggyToast.show(
        context,
        message: state.errorMessage,
        type: PiggyToastType.error,
      );
    } else if (state is CategorySaved) {
      setState(() => _saving = false);
      PiggyToast.show(
        context,
        message: UIData.success,
        type: PiggyToastType.success,
      );
      // Bypasses the PopScope: the edits were saved.
      Navigator.of(context).pop(DismissDialogAction.save);
    }
  }

  @override
  Widget build(BuildContext context) {
    final PiggyTokens tokens = PiggyTokens.of(context);
    final ThemeData theme = Theme.of(context);

    return BlocListener<CategoriesBloc, CategoriesState>(
      bloc: widget.categoriesBloc,
      // Only the outcome of a save started here is reported.
      listenWhen: (_, _) => _saving,
      listener: _onCategoriesState,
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
            title: Text(widget.title),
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
                    child: IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          SizedBox(
                            key: const Key('category-icon-picker-control'),
                            width: 64,
                            child: Material(
                              color: tokens.surfaceMuted,
                              borderRadius: BorderRadius.circular(
                                tokens.spacing.m,
                              ),
                              child: IconButton(
                                tooltip: 'Choose icon',
                                icon: AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 300),
                                  child: Icon(
                                    _icon?.data ??
                                        getCategoryIconOrDefault(null).data,
                                    key: ValueKey<IconData?>(_icon?.data),
                                  ),
                                ),
                                color: theme.colorScheme.primary,
                                onPressed: _pickIcon,
                              ),
                            ),
                          ),
                          SizedBox(width: tokens.spacing.m),
                          Expanded(
                            child: PiggyTextField(
                              controller: _categoryNameFieldController,
                              label: 'Category name',
                              textInputAction: TextInputAction.done,
                              onChanged: (_) {
                                if (!_formWasEdited) {
                                  setState(() => _formWasEdited = true);
                                }
                              },
                              onSubmitted: (_) => _saveCategory(),
                              validator: (String? value) =>
                                  (value == null || value.trim().isEmpty)
                                  ? 'Enter a category name'
                                  : null,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: tokens.spacing.xl),
                  FilledButton(
                    onPressed: _saving ? null : _saveCategory,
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

  void _saveCategory() {
    if (_saving || !(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    final Category category = widget.category ?? Category(id: null);
    category.name = _categoryNameFieldController.text.trim();
    category.icon = json.encode(
      serializeIcon(_icon ?? getCategoryIconOrDefault(null)),
    );
    setState(() => _saving = true);
    widget.categoriesBloc.add(CategorySave(category: category));
  }

  Future<bool> _confirmDiscard() => PiggyConfirmDialog.show(
    context,
    title: 'Discard unsaved changes?',
    confirmLabel: 'Discard',
    destructive: true,
  );
}
