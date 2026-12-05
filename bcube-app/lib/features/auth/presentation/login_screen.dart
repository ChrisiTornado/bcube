import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../core/network/api_error_text.dart';
import '../../../core/session/session_controller.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/bcube_card.dart';
import '../../../shared/widgets/brand.dart';
import '../../../shared/widgets/buttons.dart';
import '../../../shared/widgets/screens.dart';
import '../../../shared/validation/validators.dart';
import '../data/auth_repository.dart';

/// Email + password sign-in. The router moves on by itself once the session is set.
/// Register, password reset and Google sign-in are added in phase 2.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;
  bool _loading = false;
  Object? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_loading || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final session = await ref.read(authRepositoryProvider).login(email: _email.text, password: _password.text);
      await ref.read(sessionControllerProvider.notifier).start(session);
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BcubeScaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(BcubeSpacing.lg),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: AutofillGroup(
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Center(child: BrandBadge()),
                      const SizedBox(height: BcubeSpacing.xl),
                      BcubeCard(
                        padding: const EdgeInsets.all(BcubeSpacing.lg),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(l10n.loginTitle, style: BcubeTextStyles.display),
                            const SizedBox(height: 6),
                            Text(l10n.loginSubtitle, style: BcubeTextStyles.bodySecondary),
                            const SizedBox(height: BcubeSpacing.lg),
                            TextFormField(
                              controller: _email,
                              decoration: InputDecoration(labelText: l10n.emailLabel),
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              autocorrect: false,
                              autofillHints: const [AutofillHints.email, AutofillHints.username],
                              validator: Validators.email(l10n),
                            ),
                            const SizedBox(height: BcubeSpacing.sm),
                            TextFormField(
                              controller: _password,
                              obscureText: _obscure,
                              decoration: InputDecoration(
                                labelText: l10n.passwordLabel,
                                suffixIcon: IconButton(
                                  tooltip: _obscure ? l10n.showPassword : l10n.hidePassword,
                                  icon: Icon(_obscure ? Icons.visibility_rounded : Icons.visibility_off_rounded),
                                  onPressed: () => setState(() => _obscure = !_obscure),
                                ),
                              ),
                              textInputAction: TextInputAction.done,
                              autofillHints: const [AutofillHints.password],
                              onFieldSubmitted: (_) => _submit(),
                              validator: Validators.required(l10n.validationPasswordRequired, trim: false),
                            ),
                            if (_error != null) ...[
                              const SizedBox(height: BcubeSpacing.sm),
                              Semantics(
                                liveRegion: true,
                                child: Text(_error!.describe(l10n), style: BcubeTextStyles.error),
                              ),
                            ],
                            const SizedBox(height: BcubeSpacing.lg),
                            BcubePrimaryButton(label: l10n.loginButton, loading: _loading, onPressed: _submit),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
