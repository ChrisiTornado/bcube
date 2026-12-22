import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_messenger.dart';
import '../../../app/routes.dart';
import '../../../app/theme.dart';
import '../../../core/network/api_error_text.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/session/session_controller.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/forms/form_widgets.dart';
import '../../../shared/forms/submit_state.dart';
import '../../../shared/validation/validators.dart';
import '../../../shared/widgets/buttons.dart';
import '../application/pending_sign_up.dart';
import '../data/auth_repository.dart';
import '../data/apple_sign_in.dart';
import '../data/google_sign_in.dart';
import 'widgets/auth_form_layout.dart';

/// Email + password or Google. The router moves on by itself once the session is set.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> with SubmitState {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();

  /// Google errors are not ApiExceptions, so they get their own text.
  String? _googleError;
  bool _googleRunning = false;
  bool _appleRunning = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _googleError = null);
    await runSubmit(() async {
      final SignInResult result;
      try {
        result = await ref.read(authRepositoryProvider).login(email: _email.text, password: _password.text);
      } on ApiException catch (error) {
        // Right password, address not confirmed yet: the code screen (the server sent a code).
        final email = error.verificationRequiredEmail;
        if (email == null) rethrow;
        ref.read(pendingSignUpProvider.notifier).remember(email);
        if (error.serverMessage != null) showAppMessage(ref, error.serverMessage!);
        if (mounted) context.go(AppRoutes.verifyEmail);
        return;
      }
      await ref.read(sessionControllerProvider.notifier).start(result.session);
      showAppMessage(ref, result.message);
    });
  }

  Future<void> _loginWithGoogle() async {
    final l10n = AppLocalizations.of(context);
    setState(() {
      _googleRunning = true;
      _googleError = null;
    });
    try {
      final session = await ref.read(googleSignInProvider).signIn();
      if (session != null) await ref.read(sessionControllerProvider.notifier).start(session);
    } on GoogleVerificationRequired catch (pending) {
      // The server sent a code to this address: no session until it is entered.
      ref.read(pendingSignUpProvider.notifier).remember(pending.email);
      if (mounted) context.go(AppRoutes.verifyEmail);
    } on GoogleSignInException catch (error) {
      if (mounted) {
        setState(
          () => _googleError = error.emailUnverified ? l10n.googleErrorEmailUnverified : l10n.googleErrorGeneric,
        );
      }
    } on Exception {
      if (mounted) setState(() => _googleError = l10n.googleErrorGeneric);
    } finally {
      if (mounted) setState(() => _googleRunning = false);
    }
  }

  Future<void> _loginWithApple() async {
    final l10n = AppLocalizations.of(context);
    setState(() {
      _appleRunning = true;
      _googleError = null;
    });
    try {
      final session = await ref.read(appleSignInProvider).signIn();
      if (session != null) await ref.read(sessionControllerProvider.notifier).start(session);
    } on ApiException catch (error) {
      if (mounted) setState(() => _googleError = error.describe(l10n));
    } on Exception {
      if (mounted) setState(() => _googleError = l10n.appleErrorGeneric);
    } finally {
      if (mounted) setState(() => _appleRunning = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final busy = submitting || _googleRunning || _appleRunning;
    return AuthFormLayout(
      title: l10n.loginTitle,
      subtitle: l10n.loginSubtitle,
      footer: AuthFooterLink(
        text: l10n.loginNoAccount,
        linkLabel: l10n.loginRegisterLink,
        onPressed: () => context.push(AppRoutes.register),
      ),
      child: AutofillGroup(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              BcubeTextField(
                controller: _email,
                label: l10n.emailLabel,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email, AutofillHints.username],
                validator: Validators.email(l10n),
              ),
              formGap,
              PasswordField(
                controller: _password,
                label: l10n.passwordLabel,
                onSubmitted: (_) => _login(),
                validator: Validators.required(l10n.validationPasswordRequired, trim: false),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: busy ? null : () => context.push(AppRoutes.resetPassword),
                  child: Text(l10n.loginForgotPassword),
                ),
              ),
              FormErrorText(submitError, message: _googleError),
              const SizedBox(height: BcubeSpacing.md),
              BcubePrimaryButton(label: l10n.loginButton, loading: submitting, onPressed: busy ? null : _login),
              const SizedBox(height: BcubeSpacing.md),
              Row(
                children: [
                  const Expanded(child: Divider(color: BcubeColors.fieldStroke)),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: BcubeSpacing.sm),
                    child: Text(l10n.loginOr, style: BcubeTextStyles.caption),
                  ),
                  const Expanded(child: Divider(color: BcubeColors.fieldStroke)),
                ],
              ),
              const SizedBox(height: BcubeSpacing.md),
              BcubeSecondaryButton(
                label: l10n.loginWithGoogle,
                icon: Icons.account_circle_rounded,
                loading: _googleRunning,
                onPressed: busy ? null : _loginWithGoogle,
              ),
              if (AppleSignIn.available) ...[
                const SizedBox(height: BcubeSpacing.sm),
                BcubeSecondaryButton(
                  label: l10n.loginWithApple,
                  icon: Icons.apple_rounded,
                  loading: _appleRunning,
                  onPressed: busy ? null : _loginWithApple,
                ),
              ],
              const SizedBox(height: BcubeSpacing.sm),
              // Cubes, details and the map need no account (as on the web).
              TextButton(
                onPressed: busy ? null : () => context.go(AppRoutes.studios),
                child: Text(l10n.loginBrowseAsGuest),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
