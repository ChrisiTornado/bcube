import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../app/theme.dart';
import '../../core/config/api_base_url.dart';
import '../../core/models/user.dart';
import '../../core/session/session_controller.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/bcube_card.dart';
import '../../shared/widgets/buttons.dart';
import '../../shared/widgets/headers.dart';
import '../../shared/widgets/screens.dart';
import '../../shared/widgets/user_avatar.dart';

/// Account summary, payment history (users) and logout, for both shells. Profile editing and
/// legal follow later.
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
          if (user != null) _AccountCard(user: user),
          const SizedBox(height: BcubeSpacing.md),
          if (user != null && !user.isAdmin) ...[
            BcubeCard(
              padding: EdgeInsets.zero,
              child: ListTile(
                leading: const Icon(Icons.receipt_long_rounded, color: BcubeColors.accent),
                title: Text(l10n.settingsPayments, style: BcubeTextStyles.body),
                subtitle: Text(l10n.settingsPaymentsHint, style: BcubeTextStyles.caption),
                trailing: const Icon(Icons.chevron_right_rounded, color: BcubeColors.textSecondary),
                onTap: () => context.go(AppRoutes.payments),
              ),
            ),
            const SizedBox(height: BcubeSpacing.md),
          ],
          BcubeSecondaryButton(
            label: l10n.logout,
            icon: Icons.logout_rounded,
            foreground: BcubeColors.danger,
            onPressed: () => ref.read(sessionControllerProvider.notifier).logout(),
          ),
          if (kDebugMode) ...[const SizedBox(height: BcubeSpacing.lg), const _ServerOverrideCard()],
        ],
      ),
    );
  }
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
