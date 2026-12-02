import 'package:flutter/material.dart';
import 'package:flutter_simple_calculator/flutter_simple_calculator.dart';
import 'package:piggy_flutter/theme/piggy_app_theme.dart';

Future<double?> showAmountCalculator(
  BuildContext context, {
  double? initialAmount,
  String? currencySymbol,
}) {
  return showModalBottomSheet<double>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: PiggyAppTheme.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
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
    final calculatorHeight = (MediaQuery.sizeOf(context).height * 0.48)
        .clamp(340.0, 420.0)
        .toDouble();

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.85,
      ),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: PiggyAppTheme.lightText.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Enter amount',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  if (widget.currencySymbol != null) ...[
                    const SizedBox(width: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: PiggyAppTheme.background,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        widget.currencySymbol!,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: calculatorHeight,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: SimpleCalculator(
                    key: const ValueKey('amount-calculator'),
                    value: _value,
                    maximumDigits: 12,
                    hideSurroundingBorder: true,
                    onChanged: _onCalculatorChanged,
                    theme: CalculatorThemeData(
                      borderWidth: 0,
                      displayColor: PiggyAppTheme.background,
                      expressionColor: PiggyAppTheme.background,
                      numColor: PiggyAppTheme.background,
                      operatorColor: PiggyAppTheme.background,
                      commandColor: PiggyAppTheme.background,
                      equalColor: PiggyAppTheme.darkText,
                      displayStyle: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(
                            color: PiggyAppTheme.darkText,
                            fontWeight: FontWeight.w600,
                          ),
                      expressionStyle: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(color: PiggyAppTheme.lightText),
                      numStyle: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(color: PiggyAppTheme.darkText),
                      operatorStyle: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(color: PiggyAppTheme.darkText),
                      commandStyle: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(color: PiggyAppTheme.darkText),
                      equalStyle: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(
                            color: PiggyAppTheme.white,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
              const SizedBox(height: 12),
              FilledButton(
                key: const ValueKey('calculator-use-amount'),
                onPressed: _useAmount,
                style: FilledButton.styleFrom(
                  backgroundColor: PiggyAppTheme.darkText,
                  foregroundColor: PiggyAppTheme.white,
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: const Text('Use amount'),
              ),
            ],
          ),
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
