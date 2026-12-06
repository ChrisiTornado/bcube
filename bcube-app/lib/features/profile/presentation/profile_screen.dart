import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_messenger.dart';
import '../../../app/routes.dart';
import '../../../app/theme.dart';
import '../../../core/models/user.dart';
import '../../../core/network/api_error_text.dart';
import '../../../core/session/session_controller.dart';
import '../../../core/users/user_repository.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/forms/form_widgets.dart';
import '../../../shared/forms/submit_state.dart';
import '../../../shared/validation/validators.dart';
import '../../../shared/widgets/bcube_card.dart';
import '../../../shared/widgets/buttons.dart';
import '../../../shared/widgets/dialogs.dart';
import '../../../shared/widgets/headers.dart';
import '../../../shared/widgets/screens.dart';

/// Edit name, email and phone; delete the account (web: profile view). Google accounts can only
/// change the phone number, as the backend ignores the rest for them.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final user = ref.watch(sessionControllerProvider.select((session) => session.value?.user));
    return DetailPage(
      title: l10n.profileTitle,
      // Signed out (after deleting or an email change) the router leaves this screen.
      child: user == null ? const SizedBox.shrink() : _ProfileForm(user: user),
    );
  }
}

class _ProfileForm extends ConsumerStatefulWidget {
  const _ProfileForm({required this.user});

  final User user;

  @override
  ConsumerState<_ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends ConsumerState<_ProfileForm> with SubmitState {
  final _formKey = GlobalKey<FormState>();
  late final _firstName = TextEditingController(text: widget.user.firstName);
  late final _lastName = TextEditingController(text: widget.user.lastName);
  late final _email = TextEditingController(text: widget.user.email);
  late final _phone = TextEditingController(text: widget.user.phone);
  bool _deleting = false;

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _email.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final l10n = AppLocalizations.of(context);
    final user = widget.user;
    final emailChanged = !user.isGoogleAccount && _email.text.trim().toLowerCase() != user.email.toLowerCase();
    await runSubmit(() async {
      final updated = await ref
          .read(userRepositoryProvider)
          .updateOwnProfile(
            user: user,
            firstName: _firstName.text,
            lastName: _lastName.text,
            phone: _phone.text,
            email: _email.text,
          );
      final session = ref.read(sessionControllerProvider.notifier);
      if (emailChanged) {
        // The session token names the old address; user-service would no longer find it.
        showAppMessage(ref, l10n.profileEmailChanged);
        await session.logout();
      } else {
        await session.updateUser(updated);
        showAppMessage(ref, l10n.profileSaved);
      }
    });
  }

  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showConfirmDialog(
      context,
      title: l10n.profileDeleteTitle,
      message: l10n.profileDeleteMessage,
      confirmLabel: l10n.profileDeleteConfirm,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    setState(() => _deleting = true);
    try {
      await ref.read(userRepositoryProvider).deleteOwnAccount();
      showAppMessage(ref, l10n.profileDeleted);
      await ref.read(sessionControllerProvider.notifier).logout();
    } on Exception catch (error) {
      showAppMessage(ref, error.describe(l10n));
      if (mounted) setState(() => _deleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final google = widget.user.isGoogleAccount;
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
                  if (google) ...[
                    Text(l10n.profileGoogleHint, style: BcubeTextStyles.caption),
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
                  FormErrorText(submitError),
                  const SizedBox(height: BcubeSpacing.lg),
                  BcubePrimaryButton(label: l10n.save, loading: submitting, onPressed: _save),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: BcubeSpacing.xl),
        SectionEyebrow(title: l10n.profileDanger),
        const SizedBox(height: BcubeSpacing.sm),
        // Google accounts sign in without a password.
        if (!google) ...[
          BcubeSecondaryButton(
            label: l10n.passwordChangeTitle,
            icon: Icons.key_rounded,
            onPressed: () => context.go(widget.user.isAdmin ? AppRoutes.adminPassword : AppRoutes.password),
          ),
          const SizedBox(height: BcubeSpacing.sm),
        ],
        BcubeSecondaryButton(
          label: l10n.profileDelete,
          icon: Icons.delete_forever_rounded,
          foreground: BcubeColors.danger,
          loading: _deleting,
          onPressed: _delete,
        ),
      ],
    );
  }
}
