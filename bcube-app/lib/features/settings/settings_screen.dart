import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/language.dart';
import '../../app/routes.dart';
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
import '../../shared/widgets/dialogs.dart';
import '../../app/app_messenger.dart';
import '../../core/network/api_error_text.dart';
import '../../core/users/user_repository.dart';

/// Account summary, profile, payment methods, notifications, the admin's tools, legal and
/// logout, for both shells; guests get sign-in and registration instead.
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
            if (user.needsEmailVerification) ...[
              _LinkCard(
                links: [
                  _Link(
                    icon: Icons.mark_email_unread_rounded,
                    title: l10n.verifyEmailTitle,
                    subtitle: l10n.verifyEmailSettingsHint,
                    onTap: () => context.go(AppRoutes.verifyEmail),
                  ),
                ],
              ),
              const SizedBox(height: BcubeSpacing.md),
            ],
            _LinkCard(
              links: [
                _Link(
                  icon: Icons.person_rounded,
                  title: l10n.settingsPersonal,
                  subtitle: [user.displayName, if ((user.phone ?? '').isNotEmpty) user.phone].join(' · '),
                  onTap: () => context.go(user.isAdmin ? AppRoutes.adminProfile : AppRoutes.profile),
                ),
                _Link(
                  icon: Icons.place_rounded,
                  title: l10n.profileAddress,
                  subtitle: user.hasAddress ? '${user.street}, ${user.plz} ${user.city}' : l10n.settingsAddressMissing,
                  onTap: () => context.go(user.isAdmin ? AppRoutes.adminAddress : AppRoutes.address),
                ),
                if (!user.isAdmin)
                  _Link(
                    icon: Icons.light_mode_rounded,
                    title: l10n.myCubeTitle,
                    subtitle: l10n.myCubeSettingsHint,
                    onTap: () => context.go(AppRoutes.myCube),
                  ),
                // Google and Apple accounts sign in without a password.
                if (!user.isProviderAccount)
                  _Link(
                    icon: Icons.key_rounded,
                    title: l10n.passwordChangeTitle,
                    subtitle: l10n.settingsPasswordHint,
                    onTap: () => context.go(user.isAdmin ? AppRoutes.adminPassword : AppRoutes.password),
                  ),
                _Link(
                  icon: Icons.credit_card_rounded,
                  title: l10n.settingsPaymentMethods,
                  subtitle: l10n.settingsPaymentMethodsHint,
                  onTap: () => context.go(user.isAdmin ? AppRoutes.adminPaymentMethods : AppRoutes.paymentMethods),
                ),
                _Link(
                  icon: Icons.notifications_rounded,
                  title: l10n.settingsNotifications,
                  subtitle: l10n.settingsNotificationsHint,
                  onTap: () => context.go(user.isAdmin ? AppRoutes.adminNotifications : AppRoutes.notifications),
                ),
              ],
            ),
            if (user.isAdmin) ...[
              const SizedBox(height: BcubeSpacing.md),
              SectionEyebrow(title: l10n.settingsSectionAdmin),
              const SizedBox(height: BcubeSpacing.sm),
              _LinkCard(
                links: [
                  _Link(
                    icon: Icons.local_offer_rounded,
                    title: l10n.settingsVouchers,
                    subtitle: l10n.settingsVouchersHint,
                    onTap: () => context.go(AppRoutes.adminVouchers),
                  ),
                  _Link(
                    icon: Icons.report_rounded,
                    title: l10n.settingsIncidents,
                    subtitle: switch (ref.watch(adminUnresolvedIncidentsProvider).value) {
                      final open? when open > 0 => l10n.settingsIncidentsOpen(open),
                      _ => l10n.settingsIncidentsHint,
                    },
                    onTap: () => context.go(AppRoutes.adminIncidents),
                  ),
                  _Link(
                    icon: Icons.lock_rounded,
                    title: l10n.settingsLocks,
                    subtitle: l10n.settingsLocksHint,
                    onTap: () => context.go(AppRoutes.adminLocks),
                  ),
                  _Link(
                    icon: Icons.history_rounded,
                    title: l10n.settingsAudit,
                    subtitle: l10n.settingsAuditHint,
                    onTap: () => context.go(AppRoutes.adminAudit),
                  ),
                ],
              ),
            ],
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
          _LinkCard(
            links: [
              _Link(
                icon: Icons.language_rounded,
                title: l10n.settingsLanguage,
                subtitle: languageLabel(l10n, ref.watch(languageControllerProvider)),
                onTap: () => pickLanguage(context, ref),
              ),
            ],
          ),
          const SizedBox(height: BcubeSpacing.md),
          SectionEyebrow(title: l10n.settingsLegal),
          const SizedBox(height: BcubeSpacing.sm),
          _LinkCard(
            links: [
              _Link(
                icon: Icons.groups_rounded,
                title: l10n.settingsAbout,
                external: true,
                onTap: () => openAboutPage(ref),
              ),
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
              onPressed: () => _logout(context, ref),
            ),
            const SizedBox(height: BcubeSpacing.sm),
            const _DeleteAccountButton(),
          ],
          if (kDebugMode) ...[const SizedBox(height: BcubeSpacing.lg), const _ServerOverrideCard()],
        ],
      ),
    );
  }
}

String languageLabel(AppLocalizations l10n, AppLanguage language) => switch (language) {
  AppLanguage.system => l10n.languageSystem,
  AppLanguage.de => l10n.languageGerman,
  AppLanguage.en => l10n.languageEnglish,
};

/// Deutsch, English or the device's language; the whole app switches at once.
Future<void> pickLanguage(BuildContext context, WidgetRef ref) async {
  final l10n = AppLocalizations.of(context);
  final current = ref.read(languageControllerProvider);
  final chosen = await showModalBottomSheet<AppLanguage>(
    context: context,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final language in AppLanguage.values)
            ListTile(
              title: Text(languageLabel(l10n, language)),
              trailing: language == current ? const Icon(Icons.check_rounded, color: BcubeColors.accent) : null,
              onTap: () => Navigator.of(context).pop(language),
            ),
        ],
      ),
    ),
  );
  if (chosen == null) return;
  await ref.read(languageControllerProvider.notifier).set(chosen);
  // Signed in: stored on the account, so the web and the emails follow.
  final user = ref.read(sessionControllerProvider).value?.user;
  if (user == null) return;
  try {
    final updated = await ref.read(userRepositoryProvider).updateLanguage(languageCodeOf(chosen));
    await ref.read(sessionControllerProvider.notifier).updateUser(user.copyWith(language: updated.language));
  } on Exception catch (error) {
    if (context.mounted) showAppMessage(ref, error.describe(AppLocalizations.of(context)));
  }
}

/// Signing out ends the sessions on every device (user-service revokes all of them).
Future<void> _logout(BuildContext context, WidgetRef ref) async {
  final l10n = AppLocalizations.of(context);
  final confirmed = await showConfirmDialog(
    context,
    title: l10n.logout,
    message: l10n.logoutConfirmMessage,
    confirmLabel: l10n.logout,
    destructive: true,
  );
  if (!confirmed) return;
  await ref.read(sessionControllerProvider.notifier).logout();
  showAppMessage(ref, l10n.logoutDone);
  // Guests could stay here; after logging out the login screen is the expected place.
  if (context.mounted) context.go(AppRoutes.login);
}

/// Deletes the account after confirming; refused (with the backend's reason) while bookings are open.
class _DeleteAccountButton extends ConsumerStatefulWidget {
  const _DeleteAccountButton();

  @override
  ConsumerState<_DeleteAccountButton> createState() => _DeleteAccountButtonState();
}

class _DeleteAccountButtonState extends ConsumerState<_DeleteAccountButton> {
  bool _deleting = false;

  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showConfirmDialog(
      context,
      title: l10n.profileDeleteTitle,
      message: l10n.profileDeleteMessage,
      confirmLabel: l10n.profileDeleteConfirm,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    setState(() => _deleting = true);
    try {
      await ref.read(userRepositoryProvider).deleteOwnAccount();
      showAppMessage(ref, l10n.profileDeleted);
      await ref.read(sessionControllerProvider.notifier).logout();
    } on Exception catch (error) {
      showAppMessage(ref, error.describe(l10n));
      if (mounted) setState(() => _deleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // Rarely needed and irreversible: a quiet link, not a highlighted action (the dialog warns).
    return Center(
      child: TextButton(
        onPressed: _deleting ? null : _delete,
        style: TextButton.styleFrom(foregroundColor: BcubeColors.textSecondary),
        child: Text(l10n.profileDelete, style: BcubeTextStyles.caption.copyWith(decoration: TextDecoration.underline)),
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
