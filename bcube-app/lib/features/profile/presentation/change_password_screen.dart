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
import '../../../shared/widgets/bcube_card.dart';
import '../../../shared/widgets/buttons.dart';
import '../../../shared/widgets/screens.dart';
import '../../auth/data/auth_repository.dart';
import '../../auth/domain/password_reset_controller.dart';
import '../../auth/presentation/widgets/code_input.dart';

/// Change the password while signed in. The backend only offers the reset flow for this (as the
/// web's profile does): a code to the account's email, then the new password. One screen, the
/// step follows [passwordResetProvider]. The session stays valid.
class ChangePasswordScreen extends ConsumerStatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  ConsumerState<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen> with SubmitState {
  final _formKey = GlobalKey<FormState>();
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _showCodeError = false;

  PasswordResetController get _flow => ref.read(passwordResetProvider.notifier);

  @override
  void initState() {
    super.initState();
    // Never continue a flow started elsewhere (e.g. signed out on this device).
    Future.microtask(_flow.reset);
  }

  @override
  void dispose() {
    _code.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _sendCode(String email) async {
    _code.clear();
    await runSubmit(() async => showAppMessage(ref, await _flow.requestCode(email)));
  }

  Future<void> _verify() async {
    if (_code.text.length != 6) {
      setState(() => _showCodeError = true);
      return;
    }
    setState(() => _showCodeError = false);
    await runSubmit(() => _flow.verifyCode(_code.text));
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final email = ref.read(passwordResetProvider).email;
    final password = _password.text;
    final ok = await runSubmit(() async => showAppMessage(ref, await _flow.changePassword(password)));
    if (!ok) return;
    // A new password ends every session, this one too: sign in again with it, so only the other
    // devices are signed out.
    if (email != null) {
      try {
        final result = await ref.read(authRepositoryProvider).login(email: email, password: password);
        await ref.read(sessionControllerProvider.notifier).start(result.session);
      } on Exception {
        // The current access token still works for a while; afterwards the usual sign-in.
      }
    }
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final email = ref.watch(sessionControllerProvider.select((session) => session.value?.user.email)) ?? '';
    final flow = ref.watch(passwordResetProvider);

    final Widget step;
    if (flow.email == null) {
      step = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.passwordChangeIntro(email), style: BcubeTextStyles.bodySecondary),
          FormErrorText(submitError),
          const SizedBox(height: BcubeSpacing.lg),
          BcubePrimaryButton(
            label: l10n.passwordChangeSendCode,
            loading: submitting,
            onPressed: () => _sendCode(email),
          ),
        ],
      );
    } else if (flow.resetToken == null) {
      step = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.resetCodeSubtitle(flow.email!), style: BcubeTextStyles.bodySecondary),
          const SizedBox(height: BcubeSpacing.md),
          CodeInput(
            controller: _code,
            label: l10n.resetCodeLabel,
            enabled: !submitting,
            hasError: _showCodeError || submitError != null,
            onCompleted: (_) => _verify(),
          ),
          FormErrorText(submitError, message: _showCodeError ? l10n.validationCode : null),
          const SizedBox(height: BcubeSpacing.lg),
          BcubePrimaryButton(label: l10n.resetVerifyCode, loading: submitting, onPressed: _verify),
          const SizedBox(height: BcubeSpacing.sm),
          BcubeSecondaryButton(label: l10n.resetResendCode, onPressed: submitting ? null : () => _sendCode(email)),
        ],
      );
    } else {
      step = AutofillGroup(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.resetNewPasswordSubtitle, style: BcubeTextStyles.bodySecondary),
              const SizedBox(height: BcubeSpacing.md),
              PasswordField(
                controller: _password,
                label: l10n.newPasswordLabel,
                newPassword: true,
                textInputAction: TextInputAction.next,
                validator: Validators.newPassword(l10n),
              ),
              formGap,
              PasswordField(
                controller: _confirm,
                label: l10n.confirmPasswordLabel,
                newPassword: true,
                onSubmitted: (_) => _save(),
                validator: Validators.matches(() => _password.text, l10n.validationPasswordMismatch),
              ),
              FormErrorText(submitError),
              const SizedBox(height: BcubeSpacing.lg),
              BcubePrimaryButton(label: l10n.resetSavePassword, loading: submitting, onPressed: _save),
            ],
          ),
        ),
      );
    }

    return DetailPage(
      title: l10n.passwordChangeTitle,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(BcubeSpacing.md, BcubeSpacing.xs, BcubeSpacing.md, BcubeSpacing.xl),
        children: [BcubeCard(child: step)],
      ),
    );
  }
}
