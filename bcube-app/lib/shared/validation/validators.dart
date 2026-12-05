import '../../l10n/app_localizations.dart';

typedef StringValidator = String? Function(String? value);

/// Form validators shared by all forms (login, register, profile, admin user/studio forms).
/// Null means valid. The backend validates again; these only give quick feedback before a request
/// and mirror its rules (user-service request DTOs).
abstract final class Validators {
  static final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  /// Digits with an optional leading +, spaces, slashes, dashes and brackets; at least 6 digits.
  static final _phone = RegExp(r'^\+?[0-9 ()/\-]+$');

  /// Same minimum as RegisterRequest / ChangePasswordRequest.
  static const minPasswordLength = 8;

  static bool isEmail(String value) => _email.hasMatch(value.trim());

  static bool isPhone(String value) {
    final trimmed = value.trim();
    return _phone.hasMatch(trimmed) && trimmed.replaceAll(RegExp(r'\D'), '').length >= 6;
  }

  static StringValidator email(AppLocalizations l10n) =>
      (value) => isEmail(value ?? '') ? null : l10n.validationEmail;

  static StringValidator phone(AppLocalizations l10n) =>
      (value) => isPhone(value ?? '') ? null : l10n.validationPhone;

  /// Non-empty. Whitespace-only counts as empty unless [trim] is false (passwords).
  static StringValidator required(String message, {bool trim = true}) => (value) {
    final text = trim ? value?.trim() : value;
    return (text == null || text.isEmpty) ? message : null;
  };

  /// A new password: at least [minPasswordLength] characters.
  static StringValidator newPassword(AppLocalizations l10n) =>
      (value) => (value ?? '').length >= minPasswordLength ? null : l10n.validationPasswordLength;

  /// Must equal the current text of [other] (password confirmation).
  static StringValidator matches(String Function() other, String message) =>
      (value) => value == other() ? null : message;
}
