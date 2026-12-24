import 'dart:convert';

/// Mirrors auth.validation.js and FormControls' form guidance. The server still
/// decides account eligibility, code validity and session authorization.
abstract final class AuthValidators {
  static String? profilePhoto(List<int> bytes) {
    final png =
        bytes.length >= 8 &&
        bytes[0] == 137 &&
        bytes[1] == 80 &&
        bytes[2] == 78 &&
        bytes[3] == 71 &&
        bytes[4] == 13 &&
        bytes[5] == 10 &&
        bytes[6] == 26 &&
        bytes[7] == 10;
    final jpeg =
        bytes.length >= 3 &&
        bytes[0] == 255 &&
        bytes[1] == 216 &&
        bytes[2] == 255;
    return bytes.isEmpty || bytes.length > 5 * 1024 * 1024 || (!png && !jpeg)
        ? 'Choose a PNG or JPEG photo under 5 MB.'
        : null;
  }

  static String? name(String? value) => value == null || value.trim().isEmpty
      ? 'This field is required.'
      : value.trim().length > 100
      ? 'Use no more than 100 characters.'
      : null;
  static String? email(String? value) =>
      value == null ||
          value.length > 320 ||
          !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value.trim())
      ? 'Enter a valid email address.'
      : null;
  static String? identifier(String? value) =>
      value == null || value.trim().length < 3 || value.trim().length > 320
      ? 'Enter your email or phone number.'
      : null;
  static String? phone(String? value) =>
      value == null || !RegExp(r'^\+?[1-9]\d{7,14}$').hasMatch(value.trim())
      ? 'Use country code and 8–15 digits, without spaces.'
      : null;
  static String? password(String? value) {
    if (value == null ||
        value.length < 8 ||
        value.length > 72 ||
        utf8.encode(value).length > 72 ||
        !RegExp('[A-Z]').hasMatch(value) ||
        !RegExp('[a-z]').hasMatch(value) ||
        !RegExp('[0-9]').hasMatch(value) ||
        !RegExp('[^A-Za-z0-9]').hasMatch(value)) {
      return 'Use 8–72 characters with uppercase, lowercase, a number and a special character.';
    }
    return null;
  }

  static String? loginPassword(String? value) => value == null || value.isEmpty
      ? 'Enter your password.'
      : value.length > 72 || utf8.encode(value).length > 72
      ? 'Password must be at most 72 UTF-8 bytes.'
      : null;
  static String? code(String value) =>
      RegExp(r'^\d{6}$').hasMatch(value) ? null : 'Enter all six digits.';
}
