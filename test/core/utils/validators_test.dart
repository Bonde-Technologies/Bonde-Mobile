import 'package:bonde/core/utils/validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Validators.email', () {
    test('accepts a valid email', () {
      expect(Validators.email('user@bonde.app'), isNull);
    });

    test('rejects missing email', () {
      expect(Validators.email(''), isNotNull);
    });

    test('rejects malformed email', () {
      expect(Validators.email('not-an-email'), isNotNull);
    });
  });

  group('Validators.password', () {
    test('accepts 8+ characters', () {
      expect(Validators.password('password1'), isNull);
    });

    test('rejects short passwords', () {
      expect(Validators.password('short'), isNotNull);
    });
  });

  group('Validators.confirmPassword', () {
    test('accepts matching passwords', () {
      expect(Validators.confirmPassword('password1', 'password1'), isNull);
    });

    test('rejects mismatched passwords', () {
      expect(Validators.confirmPassword('password1', 'password2'), isNotNull);
    });
  });

  group('Validators.otp', () {
    test('accepts a 4-digit OTP', () {
      expect(Validators.otp('1234'), isNull);
    });

    test('rejects wrong length', () {
      expect(Validators.otp('12'), isNotNull);
      expect(Validators.otp('123456'), isNotNull);
    });
  });
}
