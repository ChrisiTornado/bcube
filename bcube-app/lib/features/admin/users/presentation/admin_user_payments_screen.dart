import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../payments/presentation/payments_screen.dart';
import '../application/admin_user_providers.dart';

/// Admin: one user's payment history (payment-service has no list across all users, so the
/// history is reached per user). Refunds show here; they are issued by cancelling the booking.
class AdminUserPaymentsScreen extends ConsumerWidget {
  const AdminUserPaymentsScreen({super.key, required this.userId});

  final int userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = ref.watch(adminUserProvider(userId)).value?.displayName;
    final l10n = AppLocalizations.of(context);
    return PaymentsScreen(userId: userId, title: name == null ? l10n.paymentsTitle : l10n.adminUserPaymentsTitle(name));
  }
}
