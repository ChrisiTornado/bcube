import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The address of a new e-mail account that still has to enter its code: there is no session
/// until then. Lost on restart on purpose; signing in with the password leads back to the code.
class PendingSignUp extends Notifier<String?> {
  @override
  String? build() => null;

  void remember(String email) => state = email;

  void forget() => state = null;
}

final pendingSignUpProvider = NotifierProvider<PendingSignUp, String?>(PendingSignUp.new);
