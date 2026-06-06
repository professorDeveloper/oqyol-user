import 'package:flutter_test/flutter_test.dart';
import 'package:oqyol_user/core/utils/phone_formatter.dart';

// Unit tests for the phone-normalisation business logic (Task 4.2).
// toE164() and pretty() are pure functions, so they can be tested
// without a Flutter binding or any network/UI dependency.
void main() {
  group('UzPhoneFormatter.toE164', () {
    test('adds the +998 country code to 9 local digits', () {
      expect(UzPhoneFormatter.toE164('90 123 45 67'), '+998901234567');
    });

    test('keeps a number that already contains 998', () {
      expect(UzPhoneFormatter.toE164('+998 90 123 45 67'), '+998901234567');
    });

    test('strips spaces, brackets and dashes before normalising', () {
      expect(UzPhoneFormatter.toE164('(90) 123-45-67'), '+998901234567');
    });
  });

  group('UzPhoneFormatter.pretty', () {
    test('formats a valid E.164 number into grouped digits', () {
      expect(UzPhoneFormatter.pretty('+998901234567'), '+998 90 123 45 67');
    });

    test('returns the input unchanged when length is invalid', () {
      expect(UzPhoneFormatter.pretty('+99890'), '+99890');
    });
  });
}
