import 'package:flutter_simple_calculator/flutter_simple_calculator.dart';
import 'package:material_ui/material_ui.dart';
import 'package:piggy_flutter/design_system/design_system.dart';

/// Opens the calculator in a [PiggySheet] and completes with the calculated
/// amount, or null when dismissed.
Future<double?> showAmountCalculator(
  BuildContext context, {
  double? initialAmount,
  String? currencySymbol,
}) {
  return PiggySheet.show<double>(
    context: context,
    title: 'Enter amount',
    allowExpansion: false,
    halfSize: 0.75,
    builder: (context) => AmountCalculatorSheet(
      initialAmount: initialAmount,
      currencySymbol: currencySymbol,
    ),
  );
}

class AmountCalculatorSheet extends StatefulWidget {
  const AmountCalculatorSheet({
    super.key,
    this.initialAmount,
    this.currencySymbol,
  });

  final double? initialAmount;
  final String? currencySymbol;

  @override
  State<AmountCalculatorSheet> createState() => _AmountCalculatorSheetState();
}

class _AmountCalculatorSheetState extends State<AmountCalculatorSheet> {
  late double _value;
  late bool _hasInput;
  bool _hasPendingOperation = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _value = widget.initialAmount ?? 0;
    _hasInput = widget.initialAmount != null;
  }

  void _onCalculatorChanged(String? key, double? value, String? expression) {
    setState(() {
      _error = null;
      _value = value ?? double.nan;
      if (key == 'AC') {
        _hasInput = false;
        _hasPendingOperation = false;
      } else if (const {'+', '-', '×', '÷'}.contains(key)) {
        _hasInput = true;
        _hasPendingOperation = true;
      } else if (key == '=') {
        _hasInput = true;
        _hasPendingOperation = false;
      } else if (key != null) {
        _hasInput = true;
      }
    });
  }

  void _useAmount() {
    if (!_hasInput || _hasPendingOperation || !_value.isFinite) {
      setState(() => _error = 'Enter a valid amount or calculation.');
      return;
    }
    Navigator.of(context).pop(_value);
  }

  @override
  Widget build(BuildContext context) {
    final PiggyTokens tokens = PiggyTokens.of(context);
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final double screenHeight = MediaQuery.sizeOf(context).height;
    final double calculatorHeight = (screenHeight * 0.34)
        .clamp(240.0, 360.0)
        .toDouble();
    final TextStyle? keyStyle = theme.textTheme.titleMedium?.copyWith(
      color: colors.onSurface,
    );

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: screenHeight * 0.75),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.currencySymbol != null) ...[
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: tokens.spacing.m,
                    vertical: tokens.spacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: tokens.surfaceMuted,
                    borderRadius: tokens.radii.pillBorderRadius,
                  ),
                  child: Text(
                    widget.currencySymbol!,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
              ),
              SizedBox(height: tokens.spacing.m),
            ],
            SizedBox(
              height: calculatorHeight,
              child: ClipRRect(
                borderRadius: tokens.radii.cardBorderRadius,
                child: SimpleCalculator(
                  key: const ValueKey('amount-calculator'),
                  value: _value,
                  maximumDigits: 12,
                  hideSurroundingBorder: true,
                  onChanged: _onCalculatorChanged,
                  theme: CalculatorThemeData(
                    borderWidth: 0,
                    borderColor: tokens.surface,
                    displayColor: tokens.surface,
                    expressionColor: tokens.surface,
                    numColor: tokens.surfaceMuted,
                    operatorColor: tokens.surfaceMuted,
                    commandColor: tokens.surfaceMuted,
                    equalColor: colors.primary,
                    displayStyle: theme.textTheme.headlineMedium?.copyWith(
                      color: colors.onSurface,
                      fontWeight: FontWeight.w600,
                    ),
                    expressionStyle: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                    numStyle: keyStyle,
                    operatorStyle: keyStyle,
                    commandStyle: keyStyle,
                    equalStyle: theme.textTheme.titleMedium?.copyWith(
                      color: colors.onPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
            if (_error != null) ...[
              SizedBox(height: tokens.spacing.s),
              Text(_error!, style: TextStyle(color: colors.error)),
            ],
            SizedBox(height: tokens.spacing.m),
            FilledButton(
              key: const ValueKey('calculator-use-amount'),
              onPressed: _useAmount,
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
              ),
              child: const Text('Use amount'),
            ),
          ],
        ),
      ),
    );
  }
}

String formatAmount(double value) {
  final rounded = double.parse(value.toStringAsFixed(10));
  if (rounded == rounded.truncateToDouble()) {
    return rounded.toStringAsFixed(0);
  }
  return rounded.toString();
}
