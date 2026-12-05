import '../../l10n/app_localizations.dart';

/// Form validators shared by all forms (login, register, profile, admin user/studio forms).
/// Each returns a `FormFieldValidator<String>`; null means valid.
///
/// The backend validates again; these only give quick feedback before a request.
abstract final class Validators {
  static final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static bool isEmail(String value) => _email.hasMatch(value.trim());

  static String? Function(String?) email(AppLocalizations l10n) =>
      (value) => isEmail(value ?? '') ? null : l10n.validationEmail;

  /// Non-empty. Whitespace-only counts as empty unless [trim] is false (passwords).
  static String? Function(String?) required(String message, {bool trim = true}) => (value) {
    final text = trim ? value?.trim() : value;
    return (text == null || text.isEmpty) ? message : null;
  };
}
