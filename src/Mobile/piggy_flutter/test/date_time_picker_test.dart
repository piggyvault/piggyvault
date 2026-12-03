import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:piggy_flutter/design_system/design_system.dart';
import 'package:piggy_flutter/widgets/date_time_picker.dart';

void main() {
  testWidgets('date field uses the glass picker and returns a chosen date', (
    tester,
  ) async {
    final DateTime initialDate = DateTime(2026, 6, 15);
    DateTime? chosenDate;

    await tester.pumpWidget(
      MaterialApp(
        theme: PiggyTheme.light(),
        builder: (BuildContext context, Widget? child) =>
            PiggyDesignScope(child: child!),
        home: Scaffold(
          body: DateTimePicker(
            labelText: 'Date',
            selectedDate: initialDate,
            selectedTime: const TimeOfDay(hour: 14, minute: 0),
            selectDate: (DateTime date) => chosenDate = date,
          ),
        ),
      ),
    );

    await tester.tap(find.text(DateFormat.yMMMd().format(initialDate)));
    await tester.pumpAndSettle();
    expect(find.text('Done'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(chosenDate, isNull);

    await tester.tap(find.text(DateFormat.yMMMd().format(initialDate)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('16'));
    await tester.pump();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    expect(chosenDate, DateTime(2026, 6, 16));
    expect(tester.takeException(), isNull);
  });
}
