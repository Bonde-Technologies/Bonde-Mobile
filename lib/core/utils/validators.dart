/// Form-field-level validation.
class Validators {
  const Validators._();

  static final _emailRegex = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
  static final _phoneRegex = RegExp(r'^\+[1-9]\d{6,14}$');

  static String? email(String? value) {
    if (value == null || value.isEmpty) return 'Email is required';
    if (!_emailRegex.hasMatch(value)) return 'Enter a valid email';
    return null;
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) return 'Password is required';
    if (value.length < 8) return 'Password must be at least 8 characters';
    return null;
  }

  static String? confirmPassword(String? value, String original) {
    final pwError = password(value);
    if (pwError != null) return pwError;
    if (value != original) return 'Passwords do not match';
    return null;
  }

  static String? required(String? value, [String label = 'This field']) {
    if (value == null || value.trim().isEmpty) return '$label is required';
    return null;
  }

  static String? phone(String? value) {
    if (value == null || value.isEmpty) return 'Phone number is required';
    if (!_phoneRegex.hasMatch(value)) {
      return 'Enter a valid international phone number, e.g. +2348012345678';
    }
    return null;
  }

  static String? otp(String? value, [int length = 4]) {
    if (value == null || value.isEmpty) return 'OTP is required';
    if (value.length != length) return 'OTP must be $length digits';
    return null;
  }
}
