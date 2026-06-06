import 'package:easy_localization/easy_localization.dart';

class Validators {
  Validators._();

  static final RegExp _uzPhone = RegExp(r'^\+998\d{9}$');

  static String? phone(String? value) {
    if (value == null || value.trim().isEmpty) return 'enter_phone'.tr();
    if (!_uzPhone.hasMatch(value.trim())) return 'invalid_phone'.tr();
    return null;
  }

  static String? name(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'required_field'.tr();
    if (v.length > 50) return 'too_long'.tr();
    return null;
  }
}
