import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// App-wide snackbar host. Use [showAppMessage] for feedback that must survive a navigation,
/// e.g. "Neues Passwort gespeichert" while the router moves back to login.
final scaffoldMessengerKeyProvider = Provider<GlobalKey<ScaffoldMessengerState>>(
  (ref) => GlobalKey<ScaffoldMessengerState>(),
);

void showAppMessage(WidgetRef ref, String message) {
  final messenger = ref.read(scaffoldMessengerKeyProvider).currentState;
  messenger
    ?..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
