import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_messenger.dart';
import '../../../app/routes.dart';
import '../../../app/theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/forms/address_fields.dart';
import '../../../shared/forms/form_widgets.dart';
import '../../../shared/forms/submit_state.dart';
import '../../../shared/validation/validators.dart';
import '../../../shared/widgets/buttons.dart';
import '../application/pending_sign_up.dart';
import '../data/auth_repository.dart';
import 'widgets/auth_form_layout.dart';
import 'widgets/consent_checkboxes.dart';

/// New account with email and password. Signs in directly on success (the backend returns a JWT).
class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> with SubmitState {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  final _phone = TextEditingController();
  final _address = AddressControllers();
  bool _acceptTerms = false;
  bool _confirmAdult = false;
  bool _showConsentErrors = false;

  @override
  void dispose() {
    for (final controller in [_email, _password, _firstName, _lastName, _phone]) {
      controller.dispose();
    }
    _address.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    final formValid = _formKey.currentState!.validate();
    final consented = _acceptTerms && _confirmAdult;
    setState(() => _showConsentErrors = !consented);
    if (!formValid || !consented) return;
    FocusScope.of(context).unfocus();
    await runSubmit(() async {
      final result = await ref
          .read(authRepositoryProvider)
          .register(
            email: _email.text,
            password: _password.text,
            firstName: _firstName.text,
            lastName: _lastName.text,
            phone: _phone.text,
            street: _address.street.text,
            plz: _address.plz.text,
            city: _address.city.text,
            country: _address.country.text,
            acceptTerms: _acceptTerms,
            confirmAdult: _confirmAdult,
          );
      // No session yet: only the code from the mail signs in.
      ref.read(pendingSignUpProvider.notifier).remember(result.email);
      showAppMessage(ref, result.message);
      if (mounted) context.go(AppRoutes.verifyEmail);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AuthFormLayout(
      title: l10n.registerTitle,
      subtitle: l10n.registerSubtitle,
      footer: AuthFooterLink(text: l10n.registerHaveAccount, linkLabel: l10n.registerLoginLink, onPressed: context.pop),
      child: AutofillGroup(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: BcubeTextField(
                      controller: _firstName,
                      label: l10n.firstNameLabel,
                      textCapitalization: TextCapitalization.words,
                      autofillHints: const [AutofillHints.givenName],
                      validator: Validators.required(l10n.validationFirstName),
                    ),
                  ),
                  const SizedBox(width: BcubeSpacing.sm),
                  Expanded(
                    child: BcubeTextField(
                      controller: _lastName,
                      label: l10n.lastNameLabel,
                      textCapitalization: TextCapitalization.words,
                      autofillHints: const [AutofillHints.familyName],
                      validator: Validators.required(l10n.validationLastName),
                    ),
                  ),
                ],
              ),
              formGap,
              BcubeTextField(
                controller: _email,
                label: l10n.emailLabel,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                validator: Validators.email(l10n),
              ),
              formGap,
              BcubeTextField(
                controller: _phone,
                label: l10n.phoneLabel,
                keyboardType: TextInputType.phone,
                autofillHints: const [AutofillHints.telephoneNumber],
                validator: Validators.phone(l10n),
              ),
              formGap,
              PasswordField(
                controller: _password,
                label: l10n.passwordLabel,
                newPassword: true,
                validator: Validators.newPassword(l10n),
              ),
              formGap,
              AddressFields(controllers: _address),
              const SizedBox(height: BcubeSpacing.sm),
              ConsentCheckboxes(
                acceptTerms: _acceptTerms,
                confirmAdult: _confirmAdult,
                showErrors: _showConsentErrors,
                onAcceptTerms: (value) => setState(() => _acceptTerms = value),
                onConfirmAdult: (value) => setState(() => _confirmAdult = value),
              ),
              FormErrorText(submitError),
              const SizedBox(height: BcubeSpacing.md),
              BcubePrimaryButton(label: l10n.registerButton, loading: submitting, onPressed: _register),
            ],
          ),
        ),
      ),
    );
  }
}
