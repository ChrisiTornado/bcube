import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_messenger.dart';
import '../../../app/routes.dart';
import '../../../app/theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/forms/form_widgets.dart';
import '../../../shared/forms/submit_state.dart';
import '../../../shared/validation/validators.dart';
import '../../../shared/widgets/buttons.dart';
import '../../../shared/widgets/states.dart';
import '../domain/password_reset_controller.dart';
import 'widgets/auth_form_layout.dart';
import 'widgets/code_input.dart';

/// Step 1: email -> the backend mails a 6-digit code.
class ResetEmailScreen extends ConsumerStatefulWidget {
  const ResetEmailScreen({super.key});

  @override
  ConsumerState<ResetEmailScreen> createState() => _ResetEmailScreenState();
}

class _ResetEmailScreenState extends ConsumerState<ResetEmailScreen> with SubmitState {
  final _formKey = GlobalKey<FormState>();
  late final _email = TextEditingController(text: ref.read(passwordResetProvider).email);

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!_formKey.currentState!.validate()) return;
    final ok = await runSubmit(() async {
      final message = await ref.read(passwordResetProvider.notifier).requestCode(_email.text);
      showAppMessage(ref, message);
    });
    if (ok && mounted) await context.push(AppRoutes.resetCode);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AuthFormLayout(
      title: l10n.resetTitle,
      subtitle: l10n.resetSubtitle,
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            BcubeTextField(
              controller: _email,
              label: l10n.emailLabel,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _send(),
              validator: Validators.email(l10n),
            ),
            FormErrorText(submitError),
            const SizedBox(height: BcubeSpacing.lg),
            BcubePrimaryButton(label: l10n.resetSendCode, loading: submitting, onPressed: _send),
          ],
        ),
      ),
    );
  }
}

/// Step 2: the 6-digit code. Submits by itself once all digits are entered.
class ResetCodeScreen extends ConsumerStatefulWidget {
  const ResetCodeScreen({super.key});

  @override
  ConsumerState<ResetCodeScreen> createState() => _ResetCodeScreenState();
}

class _ResetCodeScreenState extends ConsumerState<ResetCodeScreen> with SubmitState {
  final _code = TextEditingController();
  bool _resending = false;
  bool _showCodeError = false;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    if (_code.text.length != 6) {
      setState(() => _showCodeError = true);
      return;
    }
    setState(() => _showCodeError = false);
    final ok = await runSubmit(() => ref.read(passwordResetProvider.notifier).verifyCode(_code.text));
    if (ok && mounted) await context.push(AppRoutes.resetNewPassword);
  }

  Future<void> _resend(String email) async {
    setState(() => _resending = true);
    try {
      final message = await ref.read(passwordResetProvider.notifier).requestCode(email);
      _code.clear();
      showAppMessage(ref, message);
    } on Exception catch (error) {
      if (mounted) setState(() => submitError = error);
    } finally {
      if (mounted) setState(() => _resending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final email = ref.watch(passwordResetProvider).email;
    if (email == null) return const _RestartReset();

    return AuthFormLayout(
      title: l10n.resetCodeTitle,
      subtitle: l10n.resetCodeSubtitle(email),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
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
          BcubeSecondaryButton(
            label: l10n.resetResendCode,
            loading: _resending,
            onPressed: submitting ? null : () => _resend(email),
          ),
        ],
      ),
    );
  }
}

/// Step 3: the new password. Back to login on success.
class ResetNewPasswordScreen extends ConsumerStatefulWidget {
  const ResetNewPasswordScreen({super.key});

  @override
  ConsumerState<ResetNewPasswordScreen> createState() => _ResetNewPasswordScreenState();
}

class _ResetNewPasswordScreenState extends ConsumerState<ResetNewPasswordScreen> with SubmitState {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  /// Decided once: the flow clears its token after success, which must not flash the restart card.
  late final bool _verified = ref.read(passwordResetProvider).resetToken != null;

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final ok = await runSubmit(() async {
      final message = await ref.read(passwordResetProvider.notifier).changePassword(_password.text);
      showAppMessage(ref, message);
    });
    if (ok && mounted) context.go(AppRoutes.login);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (!_verified) return const _RestartReset();

    return AuthFormLayout(
      title: l10n.resetNewPasswordTitle,
      subtitle: l10n.resetNewPasswordSubtitle,
      child: AutofillGroup(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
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
      ),
    );
  }
}

/// Shown when a later step is opened without the earlier ones (e.g. after the app was restarted).
class _RestartReset extends StatelessWidget {
  const _RestartReset();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AuthFormLayout(
      title: l10n.resetTitle,
      child: EmptyStateCard(
        title: l10n.resetRestartTitle,
        message: l10n.resetRestartMessage,
        actionLabel: l10n.resetRestart,
        onAction: () => context.go(AppRoutes.resetPassword),
      ),
    );
  }
}
