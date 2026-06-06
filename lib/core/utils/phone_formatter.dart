import 'package:flutter/services.dart';

class UzPhoneFormatter extends TextInputFormatter {
  static const String prefix = '+998 ';

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (digits.startsWith('998')) digits = digits.substring(3);
    if (digits.length > 9) digits = digits.substring(0, 9);

    final buf = StringBuffer(prefix);
    for (var i = 0; i < digits.length; i++) {
      buf.write(digits[i]);
      if (i == 1 || i == 4 || i == 6) buf.write(' ');
    }
    final text = buf.toString();
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  static String toE164(String formatted) {
    final digits = formatted.replaceAll(RegExp(r'\D'), '');
    return digits.startsWith('998') ? '+$digits' : '+998$digits';
  }

  static String pretty(String e164) {
    final digits = e164.replaceAll(RegExp(r'\D'), '');
    if (digits.length != 12) return e164;
    return '+${digits.substring(0, 3)} ${digits.substring(3, 5)} '
        '${digits.substring(5, 8)} ${digits.substring(8, 10)} ${digits.substring(10)}';
  }
}
