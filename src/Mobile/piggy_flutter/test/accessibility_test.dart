import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:piggy_flutter/blocs/transaction/transaction.dart';
import 'package:piggy_flutter/screens/account/account_list.dart';
import 'package:piggy_flutter/screens/home/overview_screen.dart';
import 'package:piggy_flutter/screens/home/recent_transactions.dart';
import 'package:piggy_flutter/screens/home/user_screen.dart';
import 'package:piggy_flutter/screens/transaction/transaction_form.dart';

import 'support/tab_harness.dart';

/// Screens checked against the platform accessibility guidelines.
final List<(String, Widget)> _screens = <(String, Widget)>[
  ('Overview', const OverviewScreen()),
  ('Transactions', const RecentTransactionsPage()),
  ('Accounts', const AccountListPage()),
  ('Profile', const UserScreen()),
  (
    'Transaction form',
    Builder(
      builder: (BuildContext context) => TransactionFormPage(
        transactionsBloc: BlocProvider.of<TransactionBloc>(context),
      ),
    ),
  ),
];

/// Directories whose sources must take colors from the theme / tokens.
const List<String> _tokenOnlyDirs = <String>[
  'lib/screens',
  'lib/features',
  'lib/login',
  'lib/splash',
];

void main() {
  for (final Brightness brightness in Brightness.values) {
    group('${brightness.name} theme', () {
      for (final (String name, Widget screen) in _screens) {
        testWidgets('$name meets the accessibility guidelines', (tester) async {
          final SemanticsHandle handle = tester.ensureSemantics();
          await pumpTab(tester, screen, brightness: brightness);
          expect(tester.takeException(), isNull);

          await expectLater(tester, meetsGuideline(textContrastGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          handle.dispose();
        });
      }
    });
  }

  test('screens use theme colors instead of hard-coded literals', () {
    // `Color(0x…)` literals and `Colors.*` constants other than
    // `Colors.transparent` bypass the light / dark tokens.
    final RegExp literal = RegExp(
      r'\bColor\(\s*0x|\bColors\.(?!transparent\b)\w+',
    );
    final List<String> offenders = <String>[];

    for (final String dir in _tokenOnlyDirs) {
      final Directory directory = Directory(dir);
      expect(directory.existsSync(), isTrue, reason: '$dir is missing');
      for (final FileSystemEntity entity in directory.listSync(
        recursive: true,
      )) {
        if (entity is! File || !entity.path.endsWith('.dart')) {
          continue;
        }
        final List<String> lines = entity.readAsLinesSync();
        for (int index = 0; index < lines.length; index++) {
          final String code = lines[index].split('//').first;
          if (literal.hasMatch(code)) {
            offenders.add(
              '${entity.path}:${index + 1}: ${lines[index].trim()}',
            );
          }
        }
      }
    }

    expect(offenders, isEmpty, reason: offenders.join('\n'));
  });
}
