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
import '../application/pending_sign_up.dart';
import '../data/auth_repository.dart';
import 'widgets/auth_form_layout.dart';
import 'widgets/code_input.dart';

/// The 6-digit code from the mail (web: /auth/verify-email). Two cases, never skippable:
/// - after registering (no session): the code signs in; without it there is no way in.
/// - a new address from the profile (signed in): it counts once the code is entered.
class VerifyEmailScreen extends ConsumerStatefulWidget {
  const VerifyEmailScreen({super.key});

  @override
  ConsumerState<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends ConsumerState<VerifyEmailScreen> with SubmitState {
  final _code = TextEditingController();
  bool _resending = false;
  bool _showCodeError = false;

  /// A new address from the profile (signed in); otherwise a new account.
  bool get _change => ref.read(sessionControllerProvider).value?.user != null;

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
      if (_change) {
        final updated = await ref.read(userRepositoryProvider).confirmEmailChange(_code.text);
        await ref.read(sessionControllerProvider.notifier).updateUser(updated);
        showAppMessage(ref, l10n.verifyEmailChangeDone);
        if (mounted) context.go(AppRoutes.settings);
      } else {
        final email = ref.read(pendingSignUpProvider) ?? '';
        final result = await ref.read(authRepositoryProvider).verifyEmail(email: email, code: _code.text);
        ref.read(pendingSignUpProvider.notifier).forget();
        // The router moves on to the cubes once the session is there.
        await ref.read(sessionControllerProvider.notifier).start(result.session);
        showAppMessage(ref, result.message);
      }
    });
    if (!ok) _code.clear();
  }

  Future<void> _resend() async {
    setState(() => _resending = true);
    try {
      final message = _change
          ? await ref.read(userRepositoryProvider).resendEmailChangeCode()
          : await ref.read(authRepositoryProvider).resendSignUpCode(ref.read(pendingSignUpProvider) ?? '');
      _code.clear();
      showAppMessage(ref, message);
    } on Exception catch (error) {
      if (mounted) setState(() => submitError = error);
    } finally {
      if (mounted) setState(() => _resending = false);
    }
  }

  /// Sign-up: back to the login (the account stays locked until the code). Change: keep the old address.
  Future<void> _back() async {
    if (!_change) {
      ref.read(pendingSignUpProvider.notifier).forget();
      context.go(AppRoutes.login);
      return;
    }
    final session = ref.read(sessionControllerProvider.notifier);
    final user = ref.read(sessionControllerProvider).value?.user;
    try {
      await session.updateUser(await ref.read(userRepositoryProvider).cancelEmailChange());
    } on Exception {
      if (user != null) await session.updateUser(user.copyWith(pendingEmail: null));
    }
    if (mounted) context.go(AppRoutes.settings);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final pendingChange = ref.watch(sessionControllerProvider.select((s) => s.value?.user.pendingEmail));
    final signedIn = ref.watch(sessionControllerProvider.select((s) => s.value?.user != null));
    final email = (signedIn ? pendingChange : ref.watch(pendingSignUpProvider)) ?? '';
    return AuthFormLayout(
      title: signedIn ? l10n.verifyEmailChangeTitle : l10n.verifyEmailTitle,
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
          TextButton(
            onPressed: submitting ? null : _back,
            child: Text(signedIn ? l10n.cancel : l10n.verifyEmailBackToLogin),
          ),
          const SizedBox(height: BcubeSpacing.sm),
          Text(l10n.verifyEmailSpamHint, style: BcubeTextStyles.caption, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}
