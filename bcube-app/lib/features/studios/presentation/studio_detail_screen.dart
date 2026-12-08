import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/session/session_controller.dart';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../app/theme.dart';
import '../../../core/bookings/booking_repository.dart';
import '../../../core/models/studio.dart';
import '../../../core/network/api_error_text.dart';
import '../../../core/time/calendar_date.dart';
import '../../../core/time/clock.dart';
import '../../../core/time/vienna_time.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/guest_prompt.dart';
import '../../../shared/format/formatters.dart';
import '../../../shared/widgets/async_value_view.dart';
import '../../../shared/widgets/bcube_card.dart';
import '../../../shared/widgets/buttons.dart';
import '../../../shared/widgets/markdown_text.dart';
import '../../../shared/widgets/month_calendar.dart';
import '../../../shared/widgets/screens.dart';
import '../../../shared/widgets/text_scale.dart';
import '../application/studio_providers.dart';
import '../domain/booking_availability.dart';
import 'widgets/studio_card.dart';
import 'widgets/studio_details_sections.dart';
import 'widgets/studio_gallery.dart';

/// One cube: images, address, price, description and the booking picker.
class StudioDetailScreen extends ConsumerWidget {
  const StudioDetailScreen({super.key, required this.studioId});

  final int studioId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final value = ref.watch(studioProvider(studioId));
    return DetailPage(
      title: value.value?.name ?? l10n.tabStudios,
      child: AsyncValueView(
        value: value,
        loadingMessage: l10n.studiosLoading,
        onRetry: () => ref.invalidate(studioProvider(studioId)),
        data: (studio) => RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(bookingAvailabilityProvider(studioId));
            final _ = await ref.refresh(studioProvider(studioId).future);
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(BcubeSpacing.md, BcubeSpacing.xs, BcubeSpacing.md, BcubeSpacing.xl),
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(BcubeRadius.lg),
                child: StudioGallery(paths: studio.imageUrls),
              ),
              const SizedBox(height: BcubeSpacing.md),
              _InfoCard(studio: studio),
              if (studio.description.trim().isNotEmpty) ...[
                const SizedBox(height: BcubeSpacing.md),
                BcubeCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l10n.studioAbout, style: BcubeTextStyles.headline),
                      const SizedBox(height: BcubeSpacing.sm),
                      MarkdownText(studio.description, style: BcubeTextStyles.bodySecondary),
                    ],
                  ),
                ),
              ],
              StudioDetailsSections(studio: studio),
              const SizedBox(height: BcubeSpacing.md),
              BookingSection(studio: studio),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.studio});

  final Studio studio;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final rate = studio.hourlyRateCents;
    final price = rate != null && rate > 0 ? PriceChip(label: l10n.pricePerHour(formatEuro(rate))) : null;
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(studio.name, style: BcubeTextStyles.title),
        if (studio.address.isNotEmpty) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(Icons.place_outlined, size: 18, color: BcubeColors.accent),
              const SizedBox(width: 6),
              Expanded(child: Text(studio.address, style: BcubeTextStyles.bodySecondary)),
            ],
          ),
        ],
      ],
    );
    return BcubeCard(
      // At large text sizes the price goes below the name: side by side they overflow.
      child: usesLargeText(context)
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                details,
                if (price != null) ...[const SizedBox(height: BcubeSpacing.xs), price],
              ],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: details),
                ?price,
              ],
            ),
    );
  }
}

/// Day + time range picker. The choice lives in [bookingDraftProvider], so the checkout and a
/// return from it see the same selection.
class BookingSection extends ConsumerStatefulWidget {
  const BookingSection({super.key, required this.studio});

  final Studio studio;

  @override
  ConsumerState<BookingSection> createState() => _BookingSectionState();
}

class _BookingSectionState extends ConsumerState<BookingSection> {
  CalendarDate? _month;

  int get _id => widget.studio.id;

  @override
  void initState() {
    super.initState();
    // Preselect a day once the occupied times are known (also when they already are).
    ref.listenManual(bookingAvailabilityProvider(_id), (_, next) {
      final availability = next.value;
      if (availability == null) return;
      // Runs after the frame: initState is part of a build, where providers may not change.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) ref.read(bookingDraftProvider(_id).notifier).initialize(availability);
      });
    }, fireImmediately: true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final value = ref.watch(bookingAvailabilityProvider(_id));

    return BcubeCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.bookingSectionTitle, style: BcubeTextStyles.headline),
          const SizedBox(height: BcubeSpacing.sm),
          // No lock, or switched off by an admin (booking-service refuses it as well).
          if (widget.studio.smartlockId == null || !widget.studio.isActive)
            Text(l10n.bookingNotBookable, style: BcubeTextStyles.bodySecondary)
          else
            switch (value) {
              AsyncData(:final value) => _picker(context, value),
              AsyncError(:final error) => _AvailabilityError(
                message: '${l10n.bookingAvailabilityError}\n${error.describe(l10n)}',
                onRetry: () => ref.invalidate(bookingAvailabilityProvider(_id)),
              ),
              _ => const Padding(
                padding: EdgeInsets.all(BcubeSpacing.lg),
                child: Center(child: CircularProgressIndicator()),
              ),
            },
        ],
      ),
    );
  }

  Widget _picker(BuildContext context, BookingAvailability availability) {
    final l10n = AppLocalizations.of(context);
    final draft = ref.watch(bookingDraftProvider(_id));
    if (draft == null) return const SizedBox(height: 120);
    final controller = ref.read(bookingDraftProvider(_id).notifier);
    final now = ref.watch(clockProvider)();
    final today = CalendarDate.ofInstant(now);
    final problem = availability.problemWith(draft.day, draft.start, draft.end, now: now);
    final blocked = availability.blockedOn(draft.day);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MonthCalendar(
          month: _month ?? draft.day,
          today: today,
          selected: draft.day,
          firstMonth: today,
          lastMonth: availability.lastBookableDay(now),
          isEnabled: (day) => availability.isSelectable(day, now: now),
          hasMarker: availability.daysWithBookings.contains,
          onMonthChanged: (month) => setState(() => _month = month),
          onDaySelected: (day) => controller.selectDay(day, availability),
        ),
        const SizedBox(height: BcubeSpacing.sm),
        Text(ViennaTime.formatLongWeekdayDate(draft.day.noon), style: BcubeTextStyles.body),
        const SizedBox(height: BcubeSpacing.xs),
        if (blocked.isEmpty)
          Text(l10n.bookingDayFree, style: BcubeTextStyles.caption)
        else ...[
          // Bookings with their breaks: exactly the times that cannot be booked.
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text('${l10n.bookingBookedTimes}:', style: BcubeTextStyles.caption),
              for (final range in blocked)
                _TakenChip(label: '${formatMinutes(range.start)} – ${formatMinutes(range.end)}'),
            ],
          ),
        ],
        const SizedBox(height: BcubeSpacing.md),
        Row(
          children: [
            Expanded(
              child: _TimeField(
                label: l10n.bookingFrom,
                minutes: draft.start,
                onTap: () async {
                  final picked = await _pickSlot(
                    context,
                    title: l10n.bookingPickTime(l10n.bookingFrom),
                    selected: draft.start,
                    slots: availability.allSlots,
                    enabled: availability.startSlotsFor(draft.day, now: now).toSet(),
                  );
                  if (picked != null) controller.setStart(picked, availability);
                },
              ),
            ),
            const SizedBox(width: BcubeSpacing.sm),
            Expanded(
              child: _TimeField(
                label: l10n.bookingUntil,
                minutes: draft.end,
                onTap: () async {
                  final picked = await _pickSlot(
                    context,
                    title: l10n.bookingPickTime(l10n.bookingUntil),
                    selected: draft.end,
                    slots: [
                      for (final slot in availability.allSlots)
                        if (slot > draft.start) slot,
                    ],
                    enabled: availability.endSlotsFor(draft.day, draft.start, now: now).toSet(),
                  );
                  if (picked != null) controller.setEnd(picked);
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: BcubeSpacing.sm),
        if (problem != null)
          Semantics(
            liveRegion: true,
            child: Text(
              _problemText(l10n, problem, availability.policy.bookingLeadMinutes),
              style: BcubeTextStyles.error,
            ),
          )
        else
          Text(
            [
              formatDuration(l10n, draft.minutes),
              if ((widget.studio.hourlyRateCents ?? 0) > 0)
                formatEuro(priceCents(widget.studio.hourlyRateCents!, draft.minutes)),
            ].join(' · '),
            style: BcubeTextStyles.caption,
          ),
        const SizedBox(height: BcubeSpacing.md),
        // Guests see the free times too; booking goes through the login and back to the checkout
        // (the chosen range is kept).
        if (ref.watch(isGuestProvider))
          BcubePrimaryButton(
            label: l10n.bookingSignInToBook,
            onPressed: problem == null ? () => context.go(AppRoutes.loginFrom(AppRoutes.studioCheckout(_id))) : null,
          )
        else if (ref.watch(sessionControllerProvider.select((s) => s.value?.user.needsEmailVerification ?? false)))
        // The server refuses bookings until the address is confirmed.
        ...[
          Text(l10n.bookingVerifyEmailFirst, style: BcubeTextStyles.caption),
          const SizedBox(height: BcubeSpacing.sm),
          BcubePrimaryButton(label: l10n.verifyEmailEnterCode, onPressed: () => context.go(AppRoutes.verifyEmail)),
        ] else
          BcubePrimaryButton(
            label: l10n.bookingContinue,
            onPressed: problem == null ? () => context.go(AppRoutes.studioCheckout(_id)) : null,
          ),
      ],
    );
  }
}

String _problemText(AppLocalizations l10n, BookingRangeProblem problem, int lead) => switch (problem) {
  BookingRangeProblem.dayInPast => l10n.bookingProblemDayInPast,
  BookingRangeProblem.beyondHorizon => l10n.bookingProblemBeyondHorizon,
  BookingRangeProblem.fullyBooked => l10n.bookingProblemFullyBooked,
  BookingRangeProblem.endNotAfterStart => l10n.bookingProblemEndNotAfterStart,
  BookingRangeProblem.startTooSoon => l10n.bookingProblemStartTooSoon(lead),
  BookingRangeProblem.overlap => l10n.bookingProblemOverlap,
};

class _AvailabilityError extends StatelessWidget {
  const _AvailabilityError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(message, style: BcubeTextStyles.error),
      const SizedBox(height: BcubeSpacing.sm),
      BcubeSecondaryButton(label: AppLocalizations.of(context).retry, onPressed: onRetry),
    ],
  );
}

class _TakenChip extends StatelessWidget {
  const _TakenChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(color: BcubeColors.fieldFill, borderRadius: BorderRadius.circular(999)),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      child: Text(label, style: BcubeTextStyles.caption),
    ),
  );
}

class _TimeField extends StatelessWidget {
  const _TimeField({required this.label, required this.minutes, required this.onTap});

  final String label;
  final int minutes;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final time = formatMinutes(minutes);
    return Semantics(
      button: true,
      label: '$label $time',
      excludeSemantics: true,
      child: Material(
        color: BcubeColors.fieldFill,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(BcubeRadius.md),
          side: const BorderSide(color: BcubeColors.fieldStroke),
        ),
        child: InkWell(
          onTap: onTap,
          customBorder: RoundedRectangleBorder(borderRadius: BorderRadius.circular(BcubeRadius.md)),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: BcubeSpacing.md, vertical: BcubeSpacing.sm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: BcubeTextStyles.caption),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Expanded(child: Text(time, style: BcubeTextStyles.title)),
                    const Icon(Icons.schedule_rounded, color: BcubeColors.accent, size: 20),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A list of quarter hours in a bottom sheet; taken ones are disabled. Returns the pick.
Future<int?> _pickSlot(
  BuildContext context, {
  required String title,
  required int selected,
  required List<int> slots,
  required Set<int> enabled,
}) {
  const rowHeight = 52.0;
  final initialIndex = slots.indexOf(selected).clamp(0, slots.length);
  return showModalBottomSheet<int>(
    context: context,
    useRootNavigator: true,
    backgroundColor: BcubeColors.backgroundMiddle,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(BcubeRadius.lg))),
    builder: (context) => SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.55,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(BcubeSpacing.md),
              child: Text(title, style: BcubeTextStyles.headline),
            ),
            Expanded(
              child: ListView.builder(
                itemExtent: rowHeight,
                // Open with the current choice near the top.
                controller: ScrollController(
                  initialScrollOffset: (initialIndex - 2).clamp(0, slots.length) * rowHeight,
                ),
                itemCount: slots.length,
                itemBuilder: (context, index) {
                  final slot = slots[index];
                  final isEnabled = enabled.contains(slot);
                  final isSelected = slot == selected;
                  return ListTile(
                    enabled: isEnabled,
                    selected: isSelected,
                    title: Text(
                      formatMinutes(slot),
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                        color: isSelected
                            ? BcubeColors.accent
                            : (isEnabled ? BcubeColors.textPrimary : BcubeColors.textSecondary.withValues(alpha: 0.4)),
                        decoration: isEnabled ? null : TextDecoration.lineThrough,
                      ),
                    ),
                    trailing: isSelected ? const Icon(Icons.check_rounded, color: BcubeColors.accent) : null,
                    onTap: isEnabled ? () => Navigator.of(context).pop(slot) : null,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
