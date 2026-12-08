import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../application/offline_access.dart';
import '../../../core/time/clock.dart';
import '../../../core/time/vienna_time.dart';
import '../../../shared/widgets/bcube_card.dart';

import '../../../app/routes.dart';
import '../../../app/theme.dart';
import '../../../core/admin/admin_user_repository.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/guest_prompt.dart';
import '../../../shared/widgets/async_value_view.dart';
import '../../../shared/widgets/screens.dart';
import '../../../shared/widgets/states.dart';
import '../application/booking_providers.dart';
import 'widgets/booking_card.dart';

/// "Buchungen" tab, latest appointment first (web: bookings view). Users see their own bookings
/// with a cube filter; admins ([admin]) see everyone's, filtered by user and cube, with the
/// customer's name on each card.
class BookingsScreen extends ConsumerWidget {
  const BookingsScreen({super.key, this.admin = false});

  final bool admin;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    if (!admin && ref.watch(isGuestProvider)) {
      return TabPage(
        title: l10n.tabBookings,
        child: GuestPrompt(
          title: l10n.guestBookingsTitle,
          message: l10n.guestBookingsMessage,
          returnTo: AppRoutes.bookings,
        ),
      );
    }
    final pageProvider = admin ? adminBookingsPageProvider : bookingsPageProvider;
    final indexProvider = admin ? adminBookingsPageIndexProvider : bookingsPageIndexProvider;
    final value = ref.watch(pageProvider);
    final pageIndex = ref.watch(indexProvider);
    final filtered = admin
        ? ref.watch(adminBookingsFilterProvider.select((filter) => filter.user != null || filter.studioId != null))
        : ref.watch(bookingsStudioFilterProvider) != null;

    return TabPage(
      title: l10n.tabBookings,
      child: Column(
        children: [
          if (admin) const _AdminFilters() else ...[const _OfflinePasses(), const _StudioFilter()],
          Expanded(
            child: AsyncValueView(
              value: value,
              loadingMessage: l10n.bookingsLoading,
              onRetry: () => ref.invalidate(pageProvider),
              data: (page) => RefreshIndicator(
                onRefresh: () => ref.refresh(pageProvider.future),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    BcubeSpacing.md,
                    BcubeSpacing.xs,
                    BcubeSpacing.md,
                    BcubeSpacing.xl,
                  ),
                  children: [
                    if (page.content.isEmpty && (admin || filtered))
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: BcubeSpacing.lg),
                        child: Text(
                          admin ? l10n.adminBookingsEmpty : l10n.bookingsFilteredEmpty,
                          style: BcubeTextStyles.bodySecondary,
                          textAlign: TextAlign.center,
                        ),
                      )
                    else if (page.content.isEmpty)
                      EmptyStateCard(
                        title: l10n.bookingsEmptyTitle,
                        message: l10n.bookingsEmptyMessage,
                        actionLabel: l10n.bookingsEmptyAction,
                        onAction: () => context.go(AppRoutes.studios),
                      )
                    else
                      for (final booking in page.content) ...[
                        BookingCard(
                          booking: booking,
                          showCustomer: admin,
                          onTap: () => context.go(
                            admin ? AppRoutes.adminBookingDetail(booking.id) : AppRoutes.bookingDetail(booking.id),
                          ),
                        ),
                        const SizedBox(height: BcubeSpacing.md),
                      ],
                    PaginationFooter(
                      currentPage: pageIndex,
                      totalPages: page.totalPages,
                      loading: value.isLoading,
                      onPrevious: () => ref.read(indexProvider.notifier).goTo(pageIndex - 1),
                      onNext: () => ref.read(indexProvider.notifier).goTo(pageIndex + 1),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A sideways-scrolling row of filter chips.
class _ChipRow extends StatelessWidget {
  const _ChipRow({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 48,
    child: ListView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: BcubeSpacing.md),
      children: [
        for (final child in children)
          Padding(
            padding: const EdgeInsets.only(right: BcubeSpacing.xs),
            child: child,
          ),
      ],
    ),
  );
}

/// Users: one chip per cube (plus "all"), only when there is more than one cube.
class _StudioFilter extends ConsumerWidget {
  const _StudioFilter();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final studios = ref.watch(bookingFilterStudiosProvider).value ?? const [];
    if (studios.length < 2) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final selected = ref.watch(bookingsStudioFilterProvider);
    final filter = ref.read(bookingsStudioFilterProvider.notifier);
    return _ChipRow(
      children: [
        for (final (id, label) in [
          (null, l10n.bookingsFilterAll),
          for (final studio in studios) (studio.id, studio.name),
        ])
          ChoiceChip(label: Text(label), selected: selected == id, onSelected: (_) => filter.select(id)),
      ],
    );
  }
}

/// Admins: a user picker, the cubes and a reset.
class _AdminFilters extends ConsumerWidget {
  const _AdminFilters();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(adminBookingsFilterProvider);
    final filter = ref.read(adminBookingsFilterProvider.notifier);
    final studios = ref.watch(bookingFilterStudiosProvider).value ?? const [];
    final user = state.user;
    return _ChipRow(
      children: [
        // First, so it is never scrolled out of sight.
        if (user != null || state.studioId != null)
          ActionChip(
            avatar: const Icon(Icons.filter_alt_off_rounded, size: 18),
            label: Text(l10n.adminFilterReset),
            onPressed: filter.clear,
          ),
        InputChip(
          avatar: const Icon(Icons.person_rounded, size: 18),
          label: Text(user?.label ?? l10n.adminFilterAllUsers),
          selected: user != null,
          onPressed: () async {
            final picked = await _pickUser(context);
            if (picked != null) filter.selectUser(picked);
          },
          onDeleted: user == null ? null : () => filter.selectUser(null),
        ),
        if (studios.length > 1)
          for (final studio in studios)
            ChoiceChip(
              label: Text(studio.name),
              selected: state.studioId == studio.id,
              onSelected: (selected) => filter.selectStudio(selected ? studio.id : null),
            ),
      ],
    );
  }
}

Future<UserName?> _pickUser(BuildContext context) => showModalBottomSheet<UserName>(
  context: context,
  useRootNavigator: true,
  isScrollControlled: true,
  backgroundColor: BcubeColors.backgroundMiddle,
  shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(BcubeRadius.lg))),
  builder: (context) => const _UserPickerSheet(),
);

class _UserPickerSheet extends ConsumerStatefulWidget {
  const _UserPickerSheet();

  @override
  ConsumerState<_UserPickerSheet> createState() => _UserPickerSheetState();
}

class _UserPickerSheetState extends ConsumerState<_UserPickerSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final value = ref.watch(adminUserNamesProvider);
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.7,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(BcubeSpacing.md),
              child: Text(l10n.adminFilterPickUser, style: BcubeTextStyles.headline),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: BcubeSpacing.md),
              child: TextField(
                autofocus: false,
                decoration: InputDecoration(
                  labelText: l10n.adminFilterSearch,
                  prefixIcon: const Icon(Icons.search_rounded),
                ),
                onChanged: (text) => setState(() => _query = text.trim().toLowerCase()),
              ),
            ),
            const SizedBox(height: BcubeSpacing.sm),
            Expanded(
              child: AsyncValueView(
                value: value,
                loadingMessage: l10n.adminFilterPickUser,
                onRetry: () => ref.invalidate(adminUserNamesProvider),
                data: (names) {
                  final shown = [
                    for (final name in names)
                      if (name.label.toLowerCase().contains(_query)) name,
                  ];
                  return ListView.builder(
                    itemCount: shown.length,
                    itemBuilder: (context, index) => ListTile(
                      title: Text(shown[index].label, style: BcubeTextStyles.body),
                      onTap: () => Navigator.of(context).pop(shown[index]),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Today's door passes on the phone: shown even when the list can't load (no signal), leading to
/// the booking, where check-in and the code work offline.
class _OfflinePasses extends ConsumerWidget {
  const _OfflinePasses();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final now = ref.watch(clockProvider)();
    final passes = [
      for (final pass in ref.watch(offlineAccessProvider).value?.passes.values ?? const <DoorPass>[])
        if (pass.checkedOutAt == null && now.isBefore(pass.end)) pass,
    ]..sort((a, b) => a.start.compareTo(b.start));
    if (passes.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(BcubeSpacing.md, BcubeSpacing.xs, BcubeSpacing.md, 0),
      child: Column(
        children: [
          for (final pass in passes)
            Padding(
              padding: const EdgeInsets.only(bottom: BcubeSpacing.xs),
              child: BcubeCard(
                padding: EdgeInsets.zero,
                child: ListTile(
                  leading: const Icon(Icons.vpn_key_rounded, color: BcubeColors.accent),
                  title: Text(
                    l10n.offlineTodayBanner(pass.studioName, ViennaTime.formatTime(pass.start)),
                    style: BcubeTextStyles.body,
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.go(AppRoutes.bookingDetail(pass.bookingId)),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
