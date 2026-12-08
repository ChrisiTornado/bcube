import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../core/rules/rules.dart';
import '../bookings/application/booking_reminder_sync.dart';
import '../admin/incidents/application/admin_incident_providers.dart';
import '../../app/theme.dart';
import '../../core/config/api_base_url.dart';
import '../../core/models/user.dart';
import '../../core/session/session_controller.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/bcube_card.dart';
import '../../shared/widgets/buttons.dart';
import '../../shared/widgets/headers.dart';
import '../../shared/widgets/screens.dart';
import '../../shared/widgets/states.dart';
import '../../shared/widgets/user_avatar.dart';
import '../legal/legal_links.dart';
import '../payments/application/invoice_sharer.dart';
import '../../app/app_messenger.dart';
import '../../core/network/api_error_text.dart';
import '../../core/users/user_repository.dart';
import '../../shared/widgets/dialogs.dart';

/// Account summary, profile, payment history, vouchers (admins), legal and logout, for both
/// shells; guests get sign-in and registration instead.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final user = ref.watch(sessionControllerProvider).value?.user;

    return TabPage(
      title: l10n.tabSettings,
      child: ListView(
        padding: const EdgeInsets.all(BcubeSpacing.md),
        children: [
          if (user != null) ...[
            _AccountCard(user: user),
            const SizedBox(height: BcubeSpacing.md),
            _LinkCard(
              links: [
                _Link(
                  icon: Icons.person_rounded,
                  title: l10n.settingsProfile,
                  subtitle: l10n.settingsProfileHint,
                  onTap: () => context.go(user.isAdmin ? AppRoutes.adminProfile : AppRoutes.profile),
                ),
                // Admins have their own payment history too (web: admin payment-history).
                _Link(
                  icon: Icons.receipt_long_rounded,
                  title: l10n.settingsPayments,
                  subtitle: l10n.settingsPaymentsHint,
                  onTap: () => context.go(user.isAdmin ? AppRoutes.adminPayments : AppRoutes.payments),
                ),
                _Link(
                  icon: Icons.credit_card_rounded,
                  title: l10n.settingsPaymentMethods,
                  subtitle: l10n.settingsPaymentMethodsHint,
                  onTap: () => context.go(user.isAdmin ? AppRoutes.adminPaymentMethods : AppRoutes.paymentMethods),
                ),
                _Link(
                  icon: Icons.business_rounded,
                  title: l10n.settingsBilling,
                  subtitle: user.billingAddress?.summary ?? l10n.settingsBillingHint,
                  onTap: () => context.go(user.isAdmin ? AppRoutes.adminBilling : AppRoutes.billing),
                ),
                if (user.isAdmin)
                  _Link(
                    icon: Icons.local_offer_rounded,
                    title: l10n.settingsVouchers,
                    subtitle: l10n.settingsVouchersHint,
                    onTap: () => context.go(AppRoutes.adminVouchers),
                  ),
                if (user.isAdmin)
                  _Link(
                    icon: Icons.report_rounded,
                    title: l10n.settingsIncidents,
                    subtitle: switch (ref.watch(adminUnresolvedIncidentsProvider).value) {
                      final open? when open > 0 => l10n.settingsIncidentsOpen(open),
                      _ => l10n.settingsIncidentsHint,
                    },
                    onTap: () => context.go(AppRoutes.adminIncidents),
                  ),
                if (user.isAdmin)
                  _Link(
                    icon: Icons.lock_rounded,
                    title: l10n.settingsLocks,
                    subtitle: l10n.settingsLocksHint,
                    onTap: () => context.go(AppRoutes.adminLocks),
                  ),
                if (user.isAdmin)
                  _Link(
                    icon: Icons.history_rounded,
                    title: l10n.settingsAudit,
                    subtitle: l10n.settingsAuditHint,
                    onTap: () => context.go(AppRoutes.adminAudit),
                  ),
              ],
            ),
            const SizedBox(height: BcubeSpacing.md),
            if (!user.isAdmin) ...[const _RemindersCard(), const SizedBox(height: BcubeSpacing.sm)],
            _EmailRemindersCard(user: user),
            const SizedBox(height: BcubeSpacing.md),
            _LinkCard(
              links: [
                _Link(
                  icon: Icons.download_rounded,
                  title: l10n.settingsExport,
                  subtitle: l10n.settingsExportHint,
                  onTap: () => _exportData(context, ref),
                ),
              ],
            ),
            const SizedBox(height: BcubeSpacing.md),
          ] else ...[
            EmptyStateCard(
              title: l10n.guestSettingsTitle,
              message: l10n.guestSettingsMessage,
              actionLabel: l10n.loginButton,
              onAction: () => context.go(AppRoutes.loginFrom(AppRoutes.settings)),
            ),
            const SizedBox(height: BcubeSpacing.sm),
            BcubeSecondaryButton(label: l10n.registerTitle, onPressed: () => context.go(AppRoutes.register)),
            const SizedBox(height: BcubeSpacing.md),
          ],
          SectionEyebrow(title: l10n.settingsLegal),
          const SizedBox(height: BcubeSpacing.sm),
          _LinkCard(
            links: [
              for (final (section, icon, title) in [
                (LegalSection.impressum, Icons.description_rounded, l10n.legalImprint),
                (LegalSection.datenschutz, Icons.verified_user_rounded, l10n.legalPrivacy),
                (LegalSection.agb, Icons.gavel_rounded, l10n.legalTerms),
              ])
                _Link(icon: icon, title: title, external: true, onTap: () => openLegalPage(ref, section)),
            ],
          ),
          if (user != null) ...[
            const SizedBox(height: BcubeSpacing.lg),
            BcubeSecondaryButton(
              label: l10n.logout,
              icon: Icons.logout_rounded,
              foreground: BcubeColors.danger,
              onPressed: () async {
                await ref.read(sessionControllerProvider.notifier).logout();
                // Guests could stay here; after logging out the login screen is the expected place.
                if (context.mounted) context.go(AppRoutes.login);
              },
            ),
            const SizedBox(height: BcubeSpacing.sm),
            BcubeSecondaryButton(
              label: l10n.settingsLogoutEverywhere,
              icon: Icons.power_settings_new_rounded,
              foreground: BcubeColors.danger,
              onPressed: () => _logoutEverywhere(context, ref),
            ),
          ],
          if (kDebugMode) ...[const SizedBox(height: BcubeSpacing.lg), const _ServerOverrideCard()],
        ],
      ),
    );
  }
}

/// Everything stored about the user, as a JSON file in the share sheet.
Future<void> _exportData(BuildContext context, WidgetRef ref) async {
  final l10n = AppLocalizations.of(context);
  try {
    final bytes = await ref.read(userRepositoryProvider).exportData();
    await ref.read(invoiceSharerProvider).share(bytes, fileName: 'bcube-daten.json', mimeType: 'application/json');
  } on Exception catch (error) {
    showAppMessage(ref, error.describe(l10n));
  }
}

Future<void> _logoutEverywhere(BuildContext context, WidgetRef ref) async {
  final l10n = AppLocalizations.of(context);
  final confirmed = await showConfirmDialog(
    context,
    title: l10n.settingsLogoutEverywhere,
    message: l10n.settingsLogoutEverywhereMessage,
    confirmLabel: l10n.logout,
    destructive: true,
  );
  if (!confirmed) return;
  try {
    await ref.read(sessionControllerProvider.notifier).logoutEverywhere();
    if (context.mounted) context.go(AppRoutes.login);
  } on Exception catch (error) {
    showAppMessage(ref, error.describe(l10n));
  }
}

/// The reminder email the day before a booking (user-service preference; confirmations,
/// invoices and cancellations always come).
class _EmailRemindersCard extends ConsumerStatefulWidget {
  const _EmailRemindersCard({required this.user});

  final User user;

  @override
  ConsumerState<_EmailRemindersCard> createState() => _EmailRemindersCardState();
}

class _EmailRemindersCardState extends ConsumerState<_EmailRemindersCard> {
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

class _Link {
  const _Link({required this.icon, required this.title, required this.onTap, this.subtitle, this.external = false});

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  /// Opens outside the app's screens (in-app browser).
  final bool external;
}

/// Rows of links in one card, separated by thin lines.
class _LinkCard extends StatelessWidget {
  const _LinkCard({required this.links});

  final List<_Link> links;

  @override
  Widget build(BuildContext context) => BcubeCard(
    padding: EdgeInsets.zero,
    child: Column(
      children: [
        for (var i = 0; i < links.length; i++) ...[
          if (i > 0) const Divider(height: 1, color: BcubeColors.panelStroke),
          ListTile(
            leading: Icon(links[i].icon, color: BcubeColors.accent),
            title: Text(links[i].title, style: BcubeTextStyles.body),
            subtitle: links[i].subtitle == null ? null : Text(links[i].subtitle!, style: BcubeTextStyles.caption),
            trailing: Icon(
              links[i].external ? Icons.open_in_new_rounded : Icons.chevron_right_rounded,
              color: BcubeColors.textSecondary,
            ),
            onTap: links[i].onTap,
          ),
        ],
      ],
    ),
  );
}

class _AccountCard extends StatelessWidget {
  const _AccountCard({required this.user});

  final User user;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BcubeCard(
      child: Row(
        children: [
          UserAvatar(user: user),
          const SizedBox(width: BcubeSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionEyebrow(title: l10n.settingsAccount),
                const SizedBox(height: 4),
                Text(user.displayName, style: BcubeTextStyles.headline),
                Text(user.email, style: BcubeTextStyles.bodySecondary),
                const SizedBox(height: 8),
                BcubeTag(
                  label: user.isAdmin ? l10n.roleAdmin : l10n.roleUser,
                  icon: user.isAdmin ? Icons.admin_panel_settings_rounded : Icons.person_rounded,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Debug builds only: point the app at another server, e.g. the dev stack on a laptop in the
/// same Wi-Fi (replaces the iOS app's host/port fields and its LAN host fallback list).
class _ServerOverrideCard extends ConsumerStatefulWidget {
  const _ServerOverrideCard();

  @override
  ConsumerState<_ServerOverrideCard> createState() => _ServerOverrideCardState();
}

class _ServerOverrideCardState extends ConsumerState<_ServerOverrideCard> {
  late final TextEditingController _controller = TextEditingController(text: ref.read(serverOverrideProvider) ?? '');
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save(String? value) async {
    final l10n = AppLocalizations.of(context);
    final text = value?.trim() ?? '';
    if (text.isNotEmpty && normalizeBaseUrl(text) == null) {
      setState(() => _error = l10n.serverInvalid);
      return;
    }
    await ref.read(serverOverrideProvider.notifier).set(text.isEmpty ? null : text);
    if (!mounted) return;
    setState(() => _error = null);
    _controller.text = ref.read(serverOverrideProvider) ?? '';
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.serverSaved)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final current = ref.watch(apiBaseUrlProvider);
    return BcubeCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionEyebrow(title: l10n.serverSection),
          const SizedBox(height: 8),
          Text(l10n.serverHint, style: BcubeTextStyles.bodySecondary),
          const SizedBox(height: 4),
          Text(l10n.serverCurrent(current), style: BcubeTextStyles.body.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: BcubeSpacing.sm),
          TextField(
            controller: _controller,
            keyboardType: TextInputType.url,
            autocorrect: false,
            decoration: InputDecoration(labelText: l10n.serverFieldLabel, errorText: _error),
            onSubmitted: _save,
          ),
          const SizedBox(height: BcubeSpacing.sm),
          Row(
            children: [
              Expanded(
                child: BcubeSecondaryButton(label: l10n.reset, onPressed: () => _save(null)),
              ),
              const SizedBox(width: BcubeSpacing.sm),
              Expanded(
                child: BcubePrimaryButton(label: l10n.save, onPressed: () => _save(_controller.text)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Phone reminders before the start and the end of a booking; the minutes come from the backend.
class _RemindersCard extends ConsumerWidget {
  const _RemindersCard();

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
