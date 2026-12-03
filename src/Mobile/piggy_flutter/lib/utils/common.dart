import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_iconpicker/flutter_iconpicker.dart';
import 'package:intl/intl.dart';
import 'package:piggy_flutter/utils/font_awesome_icon_catalog.dart';

enum DismissDialogAction { cancel, discard, save }

enum DialogAction { cancel, discard, disagree, agree }

extension MoneyFormatting on double? {
  String toMoney() {
    final NumberFormat formatter = NumberFormat('#,##0.00', 'en_US');
    return formatter.format(this);
  }
}

IconPickerIcon getCategoryIconOrDefault(String? serializedIcon) {
  final defaultIcon = fontAwesomeIcons['question']!;
  if (serializedIcon == null) return defaultIcon;

  try {
    final decoded = json.decode(serializedIcon);
    if (decoded is Map<String, dynamic> &&
        decoded['pack'] == 'fontAwesomeIcons' &&
        decoded['key'] is String) {
      return fontAwesomeIcons[decoded['key'] as String] ?? defaultIcon;
    }
  } on FormatException {
    return defaultIcon;
  }

  return defaultIcon;
}

IconData getIconOrDefault(String? serializedIcon) =>
    getCategoryIconOrDefault(serializedIcon).data;
