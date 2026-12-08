import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_messenger.dart';
import '../../../app/theme.dart';
import '../../../core/session/session_controller.dart';
import '../../../core/users/user_repository.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/forms/address_fields.dart';
import '../../../shared/forms/form_widgets.dart';
import '../../../shared/forms/submit_state.dart';
import '../../../shared/validation/validators.dart';
import '../../../shared/widgets/buttons.dart';
import 'widgets/auth_form_layout.dart';
import 'widgets/consent_checkboxes.dart';

/// After a Google sign-in that came back without phone or address (or name), for an account from
/// before the address was asked for, and whenever the current terms
/// are not accepted yet (new Google account, or the terms changed). Mandatory: the router allows
/// no other screen until both are done (same rule as the web app). Pre-filled with what Google
/// provided.
class CompleteProfileScreen extends ConsumerStatefulWidget {
  const CompleteProfileScreen({super.key});

  @override
  ConsumerState<CompleteProfileScreen> createState() => _CompleteProfileScreenState();
}

class _CompleteProfileScreenState extends ConsumerState<CompleteProfileScreen> with SubmitState {
  final _formKey = GlobalKey<FormState>();
  late final _user = ref.read(sessionControllerProvider).value?.user;
  late final _firstName = TextEditingController(text: _user?.firstName);
  late final _lastName = TextEditingController(text: _user?.lastName);
  late final _phone = TextEditingController(text: _user?.phone);
  late final _address = AddressControllers(_user);
  late final _needsProfile = !(_user?.hasProfileFields ?? false);
  late final _needsTerms = _user?.termsAccepted == false;
  bool _acceptTerms = false;
  bool _confirmAdult = false;
  bool _showConsentErrors = false;

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _phone.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final user = _user;
    if (user == null || !_formKey.currentState!.validate()) return;
    final consented = !_needsTerms || (_acceptTerms && _confirmAdult);
    setState(() => _showConsentErrors = !consented);
    if (!consented) return;
    final l10n = AppLocalizations.of(context);
    await runSubmit(() async {
      final users = ref.read(userRepositoryProvider);
      var updated = user;
      if (_needsProfile) {
        updated = await users.updateOwnProfile(
          user: user,
          firstName: _firstName.text,
          lastName: _lastName.text,
          phone: _phone.text,
          street: _address.street.text,
          plz: _address.plz.text,
          city: _address.city.text,
          country: _address.country.text,
        );
      }
      if (_needsTerms) updated = await users.acceptTerms();
      await ref.read(sessionControllerProvider.notifier).updateUser(updated);
      showAppMessage(ref, _needsProfile ? l10n.profileSaved : l10n.termsUpdateAccept);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AuthFormLayout(
      title: _needsProfile ? l10n.completeProfileTitle : l10n.termsUpdateTitle,
      subtitle: _needsProfile ? l10n.completeProfileSubtitle : l10n.termsUpdateSubtitle,
      footer: TextButton(
        onPressed: () => ref.read(sessionControllerProvider.notifier).logout(),
        child: Text(l10n.logout),
      ),
      child: AutofillGroup(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_user != null) ...[
                Text(_user.email, style: BcubeTextStyles.bodySecondary),
                const SizedBox(height: BcubeSpacing.md),
              ],
              if (_needsProfile) ...[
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
                  controller: _phone,
                  label: l10n.phoneLabel,
                  keyboardType: TextInputType.phone,
                  autofillHints: const [AutofillHints.telephoneNumber],
                  validator: Validators.phone(l10n),
                ),
                formGap,
                AddressFields(controllers: _address, onSubmitted: (_) => _save()),
              ],
              if (_needsTerms) ...[
                const SizedBox(height: BcubeSpacing.sm),
                ConsentCheckboxes(
                  acceptTerms: _acceptTerms,
                  confirmAdult: _confirmAdult,
                  showErrors: _showConsentErrors,
                  onAcceptTerms: (value) => setState(() => _acceptTerms = value),
                  onConfirmAdult: (value) => setState(() => _confirmAdult = value),
                ),
              ],
              FormErrorText(submitError),
              const SizedBox(height: BcubeSpacing.lg),
              BcubePrimaryButton(
                label: _needsProfile ? l10n.completeProfileSave : l10n.termsUpdateAccept,
                loading: submitting,
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
