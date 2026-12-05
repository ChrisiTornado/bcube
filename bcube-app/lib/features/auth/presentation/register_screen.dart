import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_messenger.dart';
import '../../../app/theme.dart';
import '../../../core/session/session_controller.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/forms/form_widgets.dart';
import '../../../shared/forms/submit_state.dart';
import '../../../shared/validation/validators.dart';
import '../../../shared/widgets/buttons.dart';
import '../../legal/legal_links.dart';
import '../data/auth_repository.dart';
import 'widgets/auth_form_layout.dart';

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
  bool _acceptTerms = false;
  bool _showTermsError = false;

  @override
  void dispose() {
    for (final controller in [_email, _password, _firstName, _lastName, _phone]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _register() async {
    final formValid = _formKey.currentState!.validate();
    setState(() => _showTermsError = !_acceptTerms);
    if (!formValid || !_acceptTerms) return;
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
          );
      await ref.read(sessionControllerProvider.notifier).start(result.session);
      showAppMessage(ref, result.message);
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
              BcubeTextField(
                controller: _firstName,
                label: l10n.firstNameLabel,
                textCapitalization: TextCapitalization.words,
                autofillHints: const [AutofillHints.givenName],
                validator: Validators.required(l10n.validationFirstName),
              ),
              formGap,
              BcubeTextField(
                controller: _lastName,
                label: l10n.lastNameLabel,
                textCapitalization: TextCapitalization.words,
                autofillHints: const [AutofillHints.familyName],
                validator: Validators.required(l10n.validationLastName),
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
              const SizedBox(height: BcubeSpacing.sm),
              CheckboxListTile(
                value: _acceptTerms,
                onChanged: (value) => setState(() {
                  _acceptTerms = value ?? false;
                  if (_acceptTerms) _showTermsError = false;
                }),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                activeColor: BcubeColors.accent,
                checkColor: Colors.black,
                title: Text(l10n.registerAcceptTerms, style: BcubeTextStyles.body),
                subtitle: _showTermsError ? Text(l10n.registerTermsRequired, style: BcubeTextStyles.error) : null,
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: () => openLegalPage(ref, LegalSection.agb),
                  child: Text(l10n.registerReadTerms),
                ),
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
