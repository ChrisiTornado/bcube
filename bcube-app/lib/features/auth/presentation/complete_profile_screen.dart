import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_messenger.dart';
import '../../../app/theme.dart';
import '../../../core/session/session_controller.dart';
import '../../../core/users/user_repository.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/forms/form_widgets.dart';
import '../../../shared/forms/submit_state.dart';
import '../../../shared/validation/validators.dart';
import '../../../shared/widgets/buttons.dart';
import 'widgets/auth_form_layout.dart';

/// After a Google sign-in that came back without phone (or name). Mandatory: the router allows
/// no other screen until the profile is complete (same rule as the web app). Pre-filled with what
/// Google provided.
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

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final user = _user;
    if (user == null || !_formKey.currentState!.validate()) return;
    final l10n = AppLocalizations.of(context);
    await runSubmit(() async {
      final updated = await ref
          .read(userRepositoryProvider)
          .updateOwnProfile(user: user, firstName: _firstName.text, lastName: _lastName.text, phone: _phone.text);
      await ref.read(sessionControllerProvider.notifier).updateUser(updated);
      showAppMessage(ref, l10n.profileSaved);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AuthFormLayout(
      title: l10n.completeProfileTitle,
      subtitle: l10n.completeProfileSubtitle,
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
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _save(),
                validator: Validators.phone(l10n),
              ),
              FormErrorText(submitError),
              const SizedBox(height: BcubeSpacing.lg),
              BcubePrimaryButton(label: l10n.completeProfileSave, loading: submitting, onPressed: _save),
            ],
          ),
        ),
      ),
    );
  }
}
