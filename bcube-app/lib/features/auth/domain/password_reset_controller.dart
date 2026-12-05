import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/auth_repository.dart';

/// Progress of the three-step password reset, shared by its three screens.
class PasswordResetState {
  const PasswordResetState({this.email, this.resetToken});

  /// Set after step 1 (code sent).
  final String? email;

  /// Set after step 2 (code verified); proof for step 3.
  final String? resetToken;
}

/// email -> code -> new password. Kept in a provider rather than route parameters so the email
/// and the reset token never appear in a URL.
class PasswordResetController extends Notifier<PasswordResetState> {
  AuthRepository get _auth => ref.read(authRepositoryProvider);

  @override
  PasswordResetState build() => const PasswordResetState();

  /// Step 1. Also used for "Code erneut senden". Returns the backend message.
  Future<String> requestCode(String email) async {
    final normalized = email.trim();
    final message = await _auth.requestPasswordReset(normalized);
    state = PasswordResetState(email: normalized);
    return message;
  }

  /// Step 2.
  Future<void> verifyCode(String code) async {
    final email = _requireEmail();
    final token = await _auth.verifyResetCode(email: email, code: code);
    state = PasswordResetState(email: email, resetToken: token);
  }

  /// Step 3. Clears the flow on success and returns the backend message.
  Future<String> changePassword(String password) async {
    final email = _requireEmail();
    final token = state.resetToken;
    if (token == null) throw StateError('verifyCode must succeed before changePassword');
    final message = await _auth.changePassword(email: email, resetToken: token, password: password);
    state = const PasswordResetState();
    return message;
  }

  void reset() => state = const PasswordResetState();

  String _requireEmail() {
    final email = state.email;
    if (email == null) throw StateError('requestCode must succeed first');
    return email;
  }
}

final passwordResetProvider = NotifierProvider<PasswordResetController, PasswordResetState>(
  PasswordResetController.new,
);
