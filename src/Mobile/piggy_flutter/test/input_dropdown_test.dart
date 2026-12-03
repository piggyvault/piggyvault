import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:piggy_flutter/widgets/input_dropdown.dart';

void main() {
  testWidgets('keeps a long value within a narrow dropdown', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 128,
            child: InputDropdown(
              valueText: 'Dec 2, 2026',
              valueStyle: const TextStyle(fontSize: 22),
              onPressed: () {},
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
  });
}
