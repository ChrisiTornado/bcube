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
              ],
            ),
            const SizedBox(height: BcubeSpacing.md),
            if (!user.isAdmin) ...[const _RemindersCard(), const SizedBox(height: BcubeSpacing.md)],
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
          ],
          if (kDebugMode) ...[const SizedBox(height: BcubeSpacing.lg), const _ServerOverrideCard()],
        ],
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
