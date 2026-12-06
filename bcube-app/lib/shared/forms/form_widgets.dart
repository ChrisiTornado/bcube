import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/network/api_error_text.dart';
import '../../l10n/app_localizations.dart';

/// Inline error under a form: the backend message when there is one. Renders nothing for null.
/// Announced by screen readers when it appears.
class FormErrorText extends StatelessWidget {
  const FormErrorText(this.error, {super.key, this.message});

  final Object? error;

  /// Overrides the text derived from [error] (for errors that are not ApiExceptions).
  final String? message;

  @override
  Widget build(BuildContext context) {
    if (error == null && message == null) return const SizedBox.shrink();
    final text = message ?? error!.describe(AppLocalizations.of(context));
    return Padding(
      padding: const EdgeInsets.only(top: BcubeSpacing.sm),
      child: Semantics(liveRegion: true, child: Text(text, style: BcubeTextStyles.error)),
    );
  }
}

/// Password field with a show/hide toggle.
class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    required this.controller,
    required this.label,
    this.validator,
    this.textInputAction = TextInputAction.done,
    this.onSubmitted,
    this.newPassword = false,
  });

  final TextEditingController controller;
  final String label;
  final FormFieldValidator<String>? validator;
  final TextInputAction textInputAction;
  final ValueChanged<String>? onSubmitted;

  /// Lets the password manager suggest a new password instead of filling the stored one.
  final bool newPassword;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _obscure = true;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return TextFormField(
      controller: widget.controller,
      obscureText: _obscure,
      autocorrect: false,
      enableSuggestions: false,
      decoration: InputDecoration(
        labelText: widget.label,
        suffixIcon: IconButton(
          tooltip: _obscure ? l10n.showPassword : l10n.hidePassword,
          icon: Icon(_obscure ? Icons.visibility_rounded : Icons.visibility_off_rounded),
          onPressed: () => setState(() => _obscure = !_obscure),
        ),
      ),
      textInputAction: widget.textInputAction,
      autofillHints: [widget.newPassword ? AutofillHints.newPassword : AutofillHints.password],
      onFieldSubmitted: widget.onSubmitted,
      validator: widget.validator,
    );
  }
}

/// Plain labelled text field with the usual options, so forms stay short.
class BcubeTextField extends StatelessWidget {
  const BcubeTextField({
    super.key,
    required this.controller,
    required this.label,
    this.validator,
    this.keyboardType,
    this.autofillHints,
    this.textInputAction = TextInputAction.next,
    this.textCapitalization = TextCapitalization.none,
    this.inputFormatters,
    this.enabled = true,
    this.onSubmitted,
    this.maxLines = 1,
  });

  final TextEditingController controller;
  final String label;
  final FormFieldValidator<String>? validator;
  final TextInputType? keyboardType;
  final Iterable<String>? autofillHints;
  final TextInputAction textInputAction;
  final TextCapitalization textCapitalization;
  final List<TextInputFormatter>? inputFormatters;
  final bool enabled;
  final ValueChanged<String>? onSubmitted;

  /// More than 1 for longer text; the field then grows up to this many lines.
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      minLines: 1,
      maxLines: maxLines,
      controller: controller,
      enabled: enabled,
      decoration: InputDecoration(labelText: label),
      keyboardType: keyboardType,
      autocorrect: false,
      autofillHints: autofillHints,
      textInputAction: textInputAction,
      textCapitalization: textCapitalization,
      inputFormatters: inputFormatters,
      onFieldSubmitted: onSubmitted,
      validator: validator,
    );
  }
}

/// Vertical gap between form fields.
const formGap = SizedBox(height: BcubeSpacing.sm);
