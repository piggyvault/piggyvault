import 'dart:convert';

import 'package:flutter_iconpicker/flutter_iconpicker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:piggy_flutter/utils/common.dart';
import 'package:piggy_flutter/utils/font_awesome_icon_catalog.dart';

void main() {
  test('resolves saved Font Awesome category icons', () {
    for (final key in ['question', 'house', 'utensils', 'coffee']) {
      final selectedIcon = fontAwesomeIcons[key]!;
      final serialized = json.encode(serializeIcon(selectedIcon));

      expect(selectedIcon.pack, 'fontAwesomeIcons');
      expect(getCategoryIconOrDefault(serialized), selectedIcon);
      expect(
        getIconOrDefault(serialized).codePoint,
        selectedIcon.data.codePoint,
      );
    }
  });

  test('uses the Font Awesome question icon for missing or invalid values', () {
    final defaultIcon = fontAwesomeIcons['question']!;

    expect(getCategoryIconOrDefault(null), same(defaultIcon));
    expect(getCategoryIconOrDefault('{broken json'), same(defaultIcon));
    expect(getCategoryIconOrDefault('{}'), same(defaultIcon));
    expect(
      getCategoryIconOrDefault(
        '{"pack":"fontAwesomeIcons","key":"unknownIcon"}',
      ),
      same(defaultIcon),
    );
    expect(
      getCategoryIconOrDefault('{"pack":"material","key":"home"}'),
      same(defaultIcon),
    );
    expect(
      getIconOrDefault(null).codePoint,
      FontAwesomeIcons.question.data.codePoint,
    );
  });
}
