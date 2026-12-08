import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_messenger.dart';
import '../../../app/routes.dart';
import '../../../app/theme.dart';
import '../../../core/models/user.dart';
import '../../../core/session/session_controller.dart';
import '../../../core/users/user_repository.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/forms/address_fields.dart';
import '../../../shared/forms/form_widgets.dart';
import '../../../shared/forms/submit_state.dart';
import '../../../shared/validation/validators.dart';
import '../../../shared/widgets/bcube_card.dart';
import '../../../shared/widgets/buttons.dart';
import '../../../shared/widgets/screens.dart';

/// The two parts of the own profile, each its own screen from the settings (web: profile/personal
/// and profile/address).
enum ProfileSection { personal, address }

/// Edit the personal data (name, email, phone) or the address. user-service takes the whole
/// profile, so the other part is sent unchanged. Google accounts can only change the phone number
/// and the address, as the backend ignores the rest for them.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key, this.section = ProfileSection.personal});

  final ProfileSection section;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final user = ref.watch(sessionControllerProvider.select((session) => session.value?.user));
    return DetailPage(
      title: section == ProfileSection.personal ? l10n.settingsPersonal : l10n.profileAddress,
      // Signed out (after an email change) the router leaves this screen.
      child: user == null ? const SizedBox.shrink() : _ProfileForm(user: user, section: section),
    );
  }
}

class _ProfileForm extends ConsumerStatefulWidget {
  const _ProfileForm({required this.user, required this.section});

  final User user;
  final ProfileSection section;

  @override
  ConsumerState<_ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends ConsumerState<_ProfileForm> with SubmitState {
  final _formKey = GlobalKey<FormState>();
  late final _firstName = TextEditingController(text: widget.user.firstName);
  late final _lastName = TextEditingController(text: widget.user.lastName);
  late final _email = TextEditingController(text: widget.user.email);
  late final _phone = TextEditingController(text: widget.user.phone);
  late final _address = AddressControllers(widget.user);

  @override
  void initState() {
    super.initState();
    // The session from the login has no address: load it.
    if (!widget.user.hasAddress) _loadAddress();
  }

  Future<void> _loadAddress() async {
    try {
      final loaded = await ref.read(userRepositoryProvider).getUser(widget.user.id);
      if (!mounted) return;
      _address.fill(loaded);
      await ref
          .read(sessionControllerProvider.notifier)
          .updateUser(
            widget.user.copyWith(
              street: loaded.street,
              plz: loaded.plz,
              city: loaded.city,
              country: loaded.country,
              bookingReminders: loaded.bookingReminders,
            ),
          );
    } on Exception {
      // Typed in by hand then; saving checks it anyway.
    }
  }

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _email.dispose();
    _phone.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final l10n = AppLocalizations.of(context);
    final user = widget.user;
    final emailChanged = !user.isProviderAccount && _email.text.trim().toLowerCase() != user.email.toLowerCase();
    await runSubmit(() async {
      final updated = await ref
          .read(userRepositoryProvider)
          .updateOwnProfile(
            user: user,
            firstName: _firstName.text,
            lastName: _lastName.text,
            phone: _phone.text,
            street: _address.street.text,
            plz: _address.plz.text,
            city: _address.city.text,
            country: _address.country.text,
            email: _email.text,
          );
      final session = ref.read(sessionControllerProvider.notifier);
      await session.updateUser(updated);
      if (emailChanged && updated.pendingEmail != null) {
        // The new address counts once its code is entered; until then the old one stays.
        if (mounted) context.go(AppRoutes.verifyEmail);
        return;
      }
      showAppMessage(ref, l10n.profileSaved);
      if (mounted) context.pop();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final google = widget.user.isProviderAccount;
    final personal = widget.section == ProfileSection.personal;
    return ListView(
      padding: const EdgeInsets.fromLTRB(BcubeSpacing.md, BcubeSpacing.xs, BcubeSpacing.md, BcubeSpacing.xl),
      children: [
        BcubeCard(
          child: AutofillGroup(
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (personal) ...[
                    if (google) ...[
                      Text(
                        widget.user.isAppleAccount ? l10n.profileAppleHint : l10n.profileGoogleHint,
                        style: BcubeTextStyles.caption,
                      ),
                      const SizedBox(height: BcubeSpacing.md),
                    ],
                    BcubeTextField(
                      controller: _firstName,
                      label: l10n.firstNameLabel,
                      enabled: !google,
                      textCapitalization: TextCapitalization.words,
                      autofillHints: const [AutofillHints.givenName],
                      validator: Validators.required(l10n.validationFirstName),
                    ),
                    formGap,
                    BcubeTextField(
                      controller: _lastName,
                      label: l10n.lastNameLabel,
                      enabled: !google,
                      textCapitalization: TextCapitalization.words,
                      autofillHints: const [AutofillHints.familyName],
                      validator: Validators.required(l10n.validationLastName),
                    ),
                    formGap,
                    BcubeTextField(
                      controller: _email,
                      label: l10n.emailLabel,
                      enabled: !google,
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
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _save(),
                      validator: Validators.phone(l10n),
                    ),
                  ] else ...[
                    Text(l10n.profileAddressHint, style: BcubeTextStyles.caption),
                    const SizedBox(height: BcubeSpacing.md),
                    AddressFields(controllers: _address, onSubmitted: (_) => _save()),
                  ],
                  FormErrorText(submitError),
                  const SizedBox(height: BcubeSpacing.lg),
                  BcubePrimaryButton(label: l10n.save, loading: submitting, onPressed: _save),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
