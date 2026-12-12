import 'package:flutter/services.dart';

import '../data/libya.dart';

/// يسمح بالأرقام فقط، ويحوّل الأرقام العربية (٠-٩) تلقائياً إلى لاتينية.
class DigitsOnlyFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final cleaned =
        toWesternDigits(newValue.text).replaceAll(RegExp(r'[^0-9]'), '');
    if (cleaned == newValue.text) return newValue;
    return TextEditingValue(
      text: cleaned,
      selection: TextSelection.collapsed(offset: cleaned.length),
    );
  }
}
