import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_messenger.dart';
import '../../../app/routes.dart';
import '../../../app/theme.dart';
import '../../../core/session/session_controller.dart';
import '../../../core/users/user_repository.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/forms/form_widgets.dart';
import '../../../shared/forms/submit_state.dart';
import '../../../shared/widgets/buttons.dart';
import 'widgets/auth_form_layout.dart';
import 'widgets/code_input.dart';

/// After an e-mail sign-up (web: /auth/verify-email): the 6-digit code from the confirmation mail.
/// "Später" goes on to the cubes; booking stays blocked (by the server) until the address is
/// confirmed, and the settings keep offering this screen.
class VerifyEmailScreen extends ConsumerStatefulWidget {
  const VerifyEmailScreen({super.key});

  @override
  ConsumerState<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends ConsumerState<VerifyEmailScreen> with SubmitState {
  final _code = TextEditingController();
  bool _resending = false;
  bool _showCodeError = false;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    if (_code.text.length != 6) {
      setState(() => _showCodeError = true);
      return;
    }
    setState(() => _showCodeError = false);
    final l10n = AppLocalizations.of(context);
    final ok = await runSubmit(() async {
      final confirmed = await ref.read(userRepositoryProvider).confirmEmail(_code.text);
      final session = ref.read(sessionControllerProvider.notifier);
      final user = ref.read(sessionControllerProvider).value?.user;
      if (user != null) await session.updateUser(user.copyWith(emailVerified: confirmed.emailVerified ?? true));
      showAppMessage(ref, l10n.verifyEmailDone);
    });
    if (!ok) _code.clear();
    if (ok && mounted) _leave();
  }

  Future<void> _resend() async {
    setState(() => _resending = true);
    try {
      final message = await ref.read(userRepositoryProvider).resendEmailCode();
      _code.clear();
      showAppMessage(ref, message);
    } on Exception catch (error) {
      if (mounted) setState(() => submitError = error);
    } finally {
      if (mounted) setState(() => _resending = false);
    }
  }

  void _leave() {
    final user = ref.read(sessionControllerProvider).value?.user;
    context.go(user == null ? AppRoutes.login : AppRoutes.homeFor(user.role));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final email = ref.watch(sessionControllerProvider.select((s) => s.value?.user.email)) ?? '';
    return AuthFormLayout(
      title: l10n.verifyEmailTitle,
      subtitle: l10n.verifyEmailSubtitle(email),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CodeInput(
            controller: _code,
            label: l10n.resetCodeLabel,
            enabled: !submitting,
            hasError: _showCodeError || submitError != null,
            onCompleted: (_) => _confirm(),
          ),
          FormErrorText(submitError, message: _showCodeError ? l10n.validationCode : null),
          const SizedBox(height: BcubeSpacing.lg),
          BcubePrimaryButton(label: l10n.verifyEmailConfirm, loading: submitting, onPressed: _confirm),
          const SizedBox(height: BcubeSpacing.sm),
          BcubeSecondaryButton(
            label: l10n.resetResendCode,
            loading: _resending,
            onPressed: submitting ? null : _resend,
          ),
          const SizedBox(height: BcubeSpacing.sm),
          TextButton(onPressed: submitting ? null : _leave, child: Text(l10n.verifyEmailLater)),
          const SizedBox(height: BcubeSpacing.sm),
          Text(l10n.verifyEmailSpamHint, style: BcubeTextStyles.caption, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}
