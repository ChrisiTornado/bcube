import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_messenger.dart';
import '../../app/theme.dart';
import '../../core/models/user.dart';
import '../../core/network/api_error_text.dart';
import '../../core/rules/rules.dart';
import '../../core/session/session_controller.dart';
import '../../core/users/user_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/bcube_card.dart';
import '../../shared/widgets/screens.dart';
import '../bookings/application/booking_reminder_sync.dart';

/// The notification options (settings' "Benachrichtigungen"; web: profile/notifications):
/// push reminders on this phone (customers) and the reminder email.
class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final user = ref.watch(sessionControllerProvider.select((session) => session.value?.user));
    return DetailPage(
      title: l10n.settingsNotifications,
      child: user == null
          ? const SizedBox.shrink()
          : ListView(
              padding: const EdgeInsets.fromLTRB(BcubeSpacing.md, BcubeSpacing.xs, BcubeSpacing.md, BcubeSpacing.xl),
              children: [
                if (!user.isAdmin) ...[const PushRemindersCard(), const SizedBox(height: BcubeSpacing.sm)],
                EmailRemindersCard(user: user),
                const SizedBox(height: BcubeSpacing.md),
                Text(l10n.notificationsInfo, style: BcubeTextStyles.bodySecondary),
              ],
            ),
    );
  }
}

/// The reminder email the day before a booking (user-service preference; confirmations,
/// invoices and cancellations always come).
class EmailRemindersCard extends ConsumerStatefulWidget {
  const EmailRemindersCard({super.key, required this.user});

  final User user;

  @override
  ConsumerState<EmailRemindersCard> createState() => EmailRemindersCardState();
}

class EmailRemindersCardState extends ConsumerState<EmailRemindersCard> {
  bool _saving = false;

  Future<void> _set(bool enabled) async {
    final l10n = AppLocalizations.of(context);
    setState(() => _saving = true);
    try {
      final updated = await ref.read(userRepositoryProvider).updatePreferences(bookingReminders: enabled);
      await ref
          .read(sessionControllerProvider.notifier)
          .updateUser(widget.user.copyWith(bookingReminders: updated.bookingReminders));
    } on Exception catch (error) {
      showAppMessage(ref, error.describe(l10n));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BcubeCard(
      padding: EdgeInsets.zero,
      child: SwitchListTile(
        secondary: const Icon(Icons.mail_rounded, color: BcubeColors.accent),
        title: Text(l10n.settingsEmailReminders, style: BcubeTextStyles.body),
        subtitle: Text(l10n.settingsEmailRemindersHint, style: BcubeTextStyles.caption),
        value: widget.user.bookingReminders,
        onChanged: _saving ? null : _set,
      ),
    );
  }
}

/// Phone reminders before the start and the end of a booking; the minutes come from the backend.
class PushRemindersCard extends ConsumerWidget {
  const PushRemindersCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final policy = ref.watch(bookingPolicyProvider).value;
    final denied = ref.watch(remindersPermissionDeniedProvider);
    return BcubeCard(
      padding: EdgeInsets.zero,
      child: SwitchListTile(
        secondary: const Icon(Icons.notifications_rounded, color: BcubeColors.accent),
        title: Text(l10n.settingsReminders, style: BcubeTextStyles.body),
        subtitle: Text(
          denied
              ? l10n.settingsRemindersDenied
              : policy == null
              ? ''
              : l10n.settingsRemindersHint(
                  policy.reminderMinutesBeforeStart,
                  policy.reminderMinutesBeforeEnd.join(', '),
                ),
          style: BcubeTextStyles.caption,
        ),
        value: ref.watch(remindersEnabledProvider),
        onChanged: (enabled) => ref.read(remindersEnabledProvider.notifier).set(enabled),
      ),
    );
  }
}
