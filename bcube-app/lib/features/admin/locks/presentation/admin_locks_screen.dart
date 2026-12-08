import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/app_messenger.dart';
import '../../../../app/routes.dart';
import '../../../../app/theme.dart';
import '../../../../core/admin/admin_ops_repository.dart';
import '../../../../core/network/api_error_text.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/async_value_view.dart';
import '../../../../shared/widgets/bcube_card.dart';
import '../../../../shared/widgets/screens.dart';

/// Admin "Schlösser": every Nuki lock with state, battery, codes and the cubes that use it.
class AdminLocksScreen extends ConsumerWidget {
  const AdminLocksScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return DetailPage(
      title: l10n.settingsLocks,
      child: AsyncValueView(
        value: ref.watch(adminLocksProvider),
        loadingMessage: l10n.locksLoading,
        onRetry: () => ref.invalidate(adminLocksProvider),
        data: (overview) => RefreshIndicator(
          onRefresh: () => ref.refresh(adminLocksProvider.future),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(BcubeSpacing.md, BcubeSpacing.xs, BcubeSpacing.md, BcubeSpacing.xl),
            children: [
              if (overview.mock)
                _Banner(text: l10n.locksMockMode)
              else if (!overview.nukiReachable)
                _Banner(text: l10n.locksNukiUnreachable),
              if (overview.locks.isEmpty)
                Text(l10n.locksEmpty, style: BcubeTextStyles.bodySecondary, textAlign: TextAlign.center)
              else
                for (final lock in overview.locks) ...[_LockCard(lock: lock), const SizedBox(height: BcubeSpacing.sm)],
            ],
          ),
        ),
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: BcubeSpacing.md),
    child: BcubeCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.warning_amber_rounded, color: BcubeColors.warning),
          const SizedBox(width: BcubeSpacing.sm),
          Expanded(child: Text(text, style: BcubeTextStyles.body)),
        ],
      ),
    ),
  );
}

class _LockCard extends ConsumerWidget {
  const _LockCard({required this.lock});

  final LockStatus lock;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final warnings = [
      if (!lock.known) l10n.locksUnknown,
      if (lock.online == false) l10n.locksOffline,
      if (lock.batteryCritical ?? false) l10n.locksBatteryLow,
      if (lock.failedRemovals > 0) l10n.locksFailedRemovals(lock.failedRemovals),
      if (lock.known && lock.cubes.isEmpty) l10n.locksNoCube,
    ];
    final facts = [
      if (lock.online != null) lock.online! ? l10n.locksOnline : l10n.locksOfflineShort,
      if (lock.batteryCharge != null)
        l10n.locksBattery(lock.batteryCharge!)
      else if (lock.batteryCritical != null)
        lock.batteryCritical! ? l10n.locksBatteryCritical : l10n.locksBatteryOk,
      if (lock.doorOpen != null) lock.doorOpen! ? l10n.locksDoorOpen : l10n.locksDoorClosed,
      l10n.locksActiveCodes(lock.activeCodes),
      if (lock.pendingRemovals > 0) l10n.locksPendingRemovals(lock.pendingRemovals),
    ];
    return BcubeCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                warnings.isEmpty ? Icons.lock_rounded : Icons.lock_open_rounded,
                color: warnings.isEmpty ? BcubeColors.success : BcubeColors.warning,
              ),
              const SizedBox(width: BcubeSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(lock.name ?? l10n.locksFallbackName(lock.smartlockId), style: BcubeTextStyles.headline),
                    Text('ID ${lock.smartlockId}', style: BcubeTextStyles.caption),
                  ],
                ),
              ),
              if (lock.state != null) Text(lock.state!, style: BcubeTextStyles.caption),
            ],
          ),
          const SizedBox(height: BcubeSpacing.sm),
          Text(facts.join(' · '), style: BcubeTextStyles.bodySecondary),
          if (lock.cubes.isNotEmpty) ...[
            const SizedBox(height: BcubeSpacing.xs),
            Wrap(
              spacing: BcubeSpacing.xs,
              children: [
                for (final cube in lock.cubes)
                  ActionChip(
                    label: Text(cube.active ? cube.name : '${cube.name} (${l10n.locksCubeInactive})'),
                    onPressed: () => context.go(AppRoutes.adminStudioDetail(cube.id)),
                  ),
              ],
            ),
          ],
          for (final warning in warnings) ...[
            const SizedBox(height: BcubeSpacing.xs),
            Text('⚠ $warning', style: BcubeTextStyles.caption.copyWith(color: BcubeColors.warning)),
          ],
          if (lock.known) ...[
            const SizedBox(height: BcubeSpacing.sm),
            OutlinedButton.icon(
              key: ValueKey('open-lock-${lock.smartlockId}'),
              onPressed: () => _openRemotely(context, ref),
              icon: const Icon(Icons.lock_open_rounded),
              label: Text(l10n.locksOpenRemotely),
            ),
          ],
        ],
      ),
    );
  }

  /// Asks why (kept in the audit log), then opens the door now.
  Future<void> _openRemotely(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final reason = await showDialog<String>(context: context, builder: (_) => const _OpenLockDialog());
    if (reason == null) return;
    try {
      final result = await ref.read(adminOpsRepositoryProvider).openLock(lock.smartlockId, reason);
      showAppMessage(ref, result.message);
    } on Object catch (error) {
      showAppMessage(ref, error.describe(l10n));
    }
  }
}

class _OpenLockDialog extends StatefulWidget {
  const _OpenLockDialog();

  @override
  State<_OpenLockDialog> createState() => _OpenLockDialogState();
}

class _OpenLockDialogState extends State<_OpenLockDialog> {
  final _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      backgroundColor: BcubeColors.backgroundMiddle,
      title: Text(l10n.locksOpenTitle, style: BcubeTextStyles.title),
      content: TextField(
        key: const ValueKey('open-lock-reason'),
        controller: _reason,
        autofocus: true,
        maxLength: 300,
        decoration: InputDecoration(labelText: l10n.locksOpenReason, hintText: l10n.locksOpenReasonHint),
        onChanged: (_) => setState(() {}),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l10n.cancel)),
        TextButton(
          key: const ValueKey('open-lock-confirm'),
          onPressed: _reason.text.trim().isEmpty ? null : () => Navigator.of(context).pop(_reason.text.trim()),
          child: Text(
            l10n.locksOpenNow,
            style: const TextStyle(color: BcubeColors.danger, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}
