import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:piggy_flutter/design_system/components/piggy_overlays.dart';
import 'package:piggy_flutter/design_system/tokens/piggy_tokens.dart';

/// Themed single or multi-line text input that participates in [Form]s.
class PiggyTextField extends StatelessWidget {
  const PiggyTextField({
    super.key,
    this.controller,
    this.initialValue,
    this.label,
    this.hint,
    this.helper,
    this.prefixIcon,
    this.suffixIcon,
    this.validator,
    this.onChanged,
    this.onSubmitted,
    this.onTap,
    this.keyboardType,
    this.textInputAction,
    this.inputFormatters,
    this.focusNode,
    this.obscureText = false,
    this.readOnly = false,
    this.enabled = true,
    this.autofocus = false,
    this.maxLines = 1,
    this.minLines,
    this.textCapitalization = TextCapitalization.none,
    this.style,
    this.prefixText,
    this.suffixText,
  });

  final TextEditingController? controller;
  final String? initialValue;
  final String? label;
  final String? hint;
  final String? helper;
  final IconData? prefixIcon;
  final Widget? suffixIcon;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onTap;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final List<TextInputFormatter>? inputFormatters;
  final FocusNode? focusNode;
  final bool obscureText;
  final bool readOnly;
  final bool enabled;
  final bool autofocus;
  final int? maxLines;
  final int? minLines;
  final TextCapitalization textCapitalization;
  final TextStyle? style;

  /// Shown before / after the value (e.g. a currency symbol and code).
  final String? prefixText;
  final String? suffixText;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      initialValue: initialValue,
      focusNode: focusNode,
      validator: validator,
      onChanged: onChanged,
      onFieldSubmitted: onSubmitted,
      onTap: onTap,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      inputFormatters: inputFormatters,
      obscureText: obscureText,
      readOnly: readOnly,
      enabled: enabled,
      autofocus: autofocus,
      maxLines: obscureText ? 1 : maxLines,
      minLines: obscureText ? null : minLines,
      textCapitalization: textCapitalization,
      style: style,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        helperText: helper,
        prefixIcon: prefixIcon == null ? null : Icon(prefixIcon),
        suffixIcon: suffixIcon,
        prefixText: prefixText,
        prefixStyle: style,
        suffixText: suffixText,
        suffixStyle: style,
      ),
    );
  }
}

/// Themed dropdown that participates in [Form]s.
class PiggyDropdown<T> extends StatelessWidget {
  const PiggyDropdown({
    super.key,
    required this.items,
    required this.itemLabel,
    required this.onChanged,
    this.value,
    this.label,
    this.hint,
    this.validator,
    this.itemLeading,
    this.itemSubtitle,
    this.searchHint,
    this.emptyMessage,
  });

  final List<T> items;
  final String Function(T item) itemLabel;
  final ValueChanged<T?>? onChanged;
  final T? value;
  final String? label;
  final String? hint;
  final FormFieldValidator<T>? validator;
  final Widget? Function(T item)? itemLeading;
  final String? Function(T item)? itemSubtitle;
  final String? searchHint;
  final String? emptyMessage;

  @override
  Widget build(BuildContext context) {
    return FormField<T>(
      // Rebuild the field state when the selected value changes externally.
      key: ValueKey<T?>(value),
      initialValue: value,
      validator: validator,
      builder: (FormFieldState<T> field) => InputDecorator(
        isEmpty: field.value == null,
        decoration: InputDecoration(
          labelText: label,
          floatingLabelBehavior: FloatingLabelBehavior.always,
          errorText: field.errorText,
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(
            PiggyTokens.of(context).radii.card,
          ),
          onTap: onChanged == null
              ? null
              : () async {
                  final T? selectedItem = await PiggySheet.show<T>(
                    context: context,
                    title: hint ?? label ?? 'Choose an option',
                    builder: (BuildContext context) => _PiggyDropdownPicker<T>(
                      items: items,
                      itemLabel: itemLabel,
                      itemLeading: itemLeading,
                      itemSubtitle: itemSubtitle,
                      selectedValue: field.value,
                      searchHint:
                          searchHint ??
                          'Search ${label?.toLowerCase() ?? 'options'}',
                      emptyMessage: emptyMessage,
                    ),
                  );
                  if (!context.mounted || selectedItem == null) return;
                  field.didChange(selectedItem);
                  onChanged?.call(selectedItem);
                },
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 24),
            child: Row(
              children: <Widget>[
                if (field.value != null && itemLeading != null) ...<Widget>[
                  itemLeading!(field.value as T)!,
                  SizedBox(width: PiggyTokens.of(context).spacing.m),
                ],
                Expanded(
                  child: Text(
                    field.value == null
                        ? hint ?? 'Select an option'
                        : itemLabel(field.value as T),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: field.value == null
                          ? Theme.of(context).colorScheme.onSurfaceVariant
                          : Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ),
                Icon(
                  Icons.keyboard_arrow_down,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PiggyDropdownPicker<T> extends StatefulWidget {
  const _PiggyDropdownPicker({
    required this.items,
    required this.itemLabel,
    required this.selectedValue,
    required this.searchHint,
    this.itemLeading,
    this.itemSubtitle,
    this.emptyMessage,
  });

  final List<T> items;
  final String Function(T item) itemLabel;
  final T? selectedValue;
  final String searchHint;
  final Widget? Function(T item)? itemLeading;
  final String? Function(T item)? itemSubtitle;
  final String? emptyMessage;

  @override
  State<_PiggyDropdownPicker<T>> createState() =>
      _PiggyDropdownPickerState<T>();
}

class _PiggyDropdownPickerState<T> extends State<_PiggyDropdownPicker<T>> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final PiggyTokens tokens = PiggyTokens.of(context);
    final List<T> filteredItems = widget.items.where((T item) {
      return widget.itemLabel(item).toLowerCase().contains(_query);
    }).toList();

    return SizedBox(
      height: (MediaQuery.sizeOf(context).height * 0.42).clamp(280.0, 480.0),
      child: Column(
        children: <Widget>[
          PiggySearchBar(
            placeholder: widget.searchHint,
            onChanged: (String query) =>
                setState(() => _query = query.trim().toLowerCase()),
          ),
          SizedBox(height: tokens.spacing.s),
          Expanded(
            child: filteredItems.isEmpty
                ? Center(
                    child: Text(
                      widget.emptyMessage ??
                          (widget.items.isEmpty
                              ? 'No options available.'
                              : 'No options match your search.'),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: EdgeInsets.zero,
                    itemCount: filteredItems.length,
                    separatorBuilder: (_, _) =>
                        SizedBox(height: tokens.spacing.xs),
                    itemBuilder: (BuildContext context, int index) {
                      final T item = filteredItems[index];
                      final Widget? leading = widget.itemLeading?.call(item);
                      final String? subtitle = widget.itemSubtitle?.call(item);
                      final bool isSelected = item == widget.selectedValue;
                      return ListTile(
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: tokens.spacing.s,
                        ),
                        leading: leading,
                        title: Text(widget.itemLabel(item)),
                        subtitle: subtitle == null ? null : Text(subtitle),
                        selected: isSelected,
                        trailing: isSelected
                            ? Icon(
                                Icons.check_circle,
                                color: theme.colorScheme.primary,
                              )
                            : null,
                        onTap: () => Navigator.of(context).pop(item),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

/// A segment of [PiggySegmentedControl].
@immutable
class PiggySegment<T> {
  const PiggySegment({required this.value, required this.label, this.icon});

  final T value;
  final String label;
  final IconData? icon;
}

/// Lightweight glass segmented control for switching between a few options.
class PiggySegmentedControl<T> extends StatelessWidget {
  const PiggySegmentedControl({
    super.key,
    required this.segments,
    required this.selected,
    required this.onChanged,
    this.enabled = true,
  });

  final List<PiggySegment<T>> segments;
  final T selected;
  final ValueChanged<T> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final int selectedIndex = segments.indexWhere(
      (PiggySegment<T> segment) => segment.value == selected,
    );
    final TextStyle? labelStyle = theme.textTheme.labelLarge;

    return GlassSegmentedControl(
      segments: <GlassSegment>[
        for (final PiggySegment<T> segment in segments)
          GlassSegment(
            label: segment.label,
            icon: segment.icon == null ? null : Icon(segment.icon),
            semanticLabel: segment.label,
          ),
      ],
      selectedIndex: selectedIndex < 0 ? 0 : selectedIndex,
      enabled: enabled,
      // Segments are `height - 4` tall; 52 keeps each one >= 48 (tap target).
      height: 52,
      selectedTextStyle: labelStyle?.copyWith(
        color: theme.colorScheme.onSurface,
        fontWeight: FontWeight.w700,
      ),
      unselectedTextStyle: labelStyle?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
        fontWeight: FontWeight.w500,
      ),
      onSegmentSelected: (int index) => onChanged(segments[index].value),
    );
  }
}

/// Pill-shaped search field for lists and pickers.
///
/// The whole pill is the text field's hit area (at least 48 high, so it meets
/// the Android tap-target guideline); clear and cancel live in the suffix and
/// carry tooltips.
class PiggySearchBar extends StatefulWidget {
  const PiggySearchBar({
    super.key,
    this.controller,
    this.focusNode,
    this.placeholder = 'Search',
    this.onChanged,
    this.onSubmitted,
    this.onCancel,
    this.autofocus = false,
  });

  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String placeholder;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onCancel;
  final bool autofocus;

  /// Minimum height of the pill.
  static const double minHeight = 48;

  @override
  State<PiggySearchBar> createState() => _PiggySearchBarState();
}

class _PiggySearchBarState extends State<PiggySearchBar> {
  TextEditingController? _ownController;
  FocusNode? _ownFocusNode;

  TextEditingController get _controller =>
      widget.controller ?? (_ownController ??= TextEditingController());

  FocusNode get _focusNode =>
      widget.focusNode ?? (_ownFocusNode ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _controller.addListener(_rebuild);
    _focusNode.addListener(_rebuild);
  }

  @override
  void didUpdateWidget(PiggySearchBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      (oldWidget.controller ?? _ownController)?.removeListener(_rebuild);
      _controller.addListener(_rebuild);
    }
    if (oldWidget.focusNode != widget.focusNode) {
      (oldWidget.focusNode ?? _ownFocusNode)?.removeListener(_rebuild);
      _focusNode.addListener(_rebuild);
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_rebuild);
    _focusNode.removeListener(_rebuild);
    _ownController?.dispose();
    _ownFocusNode?.dispose();
    super.dispose();
  }

  void _rebuild() {
    if (mounted) {
      setState(() {});
    }
  }

  void _handleClear() {
    _controller.clear();
    widget.onChanged?.call('');
  }

  void _handleCancel() {
    _controller.clear();
    _focusNode.unfocus();
    widget.onCancel?.call();
    widget.onChanged?.call('');
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final PiggyTokens tokens = PiggyTokens.of(context);
    final BorderRadius radius = BorderRadius.circular(tokens.radii.pill);
    final bool hasText = _controller.text.isNotEmpty;
    final bool showCancel = widget.onCancel != null && _focusNode.hasFocus;

    final List<Widget> suffix = <Widget>[
      if (hasText)
        IconButton(
          tooltip: MaterialLocalizations.of(context).deleteButtonTooltip,
          icon: const Icon(Icons.cancel),
          color: colors.onSurfaceVariant,
          onPressed: _handleClear,
        ),
      if (showCancel)
        IconButton(
          tooltip: MaterialLocalizations.of(context).cancelButtonLabel,
          icon: const Icon(Icons.close),
          color: colors.onSurfaceVariant,
          onPressed: _handleCancel,
        ),
    ];

    return TextField(
      controller: _controller,
      focusNode: _focusNode,
      autofocus: widget.autofocus,
      onChanged: widget.onChanged,
      onSubmitted: widget.onSubmitted,
      textInputAction: TextInputAction.search,
      style: theme.textTheme.bodyLarge?.copyWith(color: colors.onSurface),
      decoration: InputDecoration(
        hintText: widget.placeholder,
        hintStyle: theme.textTheme.bodyLarge?.copyWith(
          color: colors.onSurfaceVariant,
        ),
        filled: true,
        fillColor: tokens.surfaceMuted,
        isDense: true,
        constraints: const BoxConstraints(minHeight: PiggySearchBar.minHeight),
        contentPadding: EdgeInsets.symmetric(
          horizontal: tokens.spacing.l,
          vertical: tokens.spacing.m,
        ),
        prefixIcon: Icon(Icons.search, color: colors.onSurfaceVariant),
        suffixIcon: suffix.isEmpty
            ? null
            : Row(mainAxisSize: MainAxisSize.min, children: suffix),
        border: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: colors.primary, width: 1.5),
        ),
      ),
    );
  }
}
