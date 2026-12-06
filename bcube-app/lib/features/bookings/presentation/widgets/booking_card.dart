import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';
import '../../../../core/models/booking.dart';
import '../../../../core/time/vienna_time.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/bcube_card.dart';
import '../../../../shared/widgets/headers.dart';
import '../booking_status_text.dart';

/// One booking in the list: cube, day, time and status.
class BookingCard extends StatelessWidget {
  const BookingCard({super.key, required this.booking, required this.onTap, this.showCustomer = false});

  final Booking booking;

  /// Admin lists: who booked it.
  final bool showCustomer;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final finished = booking.status == BookingStatus.cancelled || booking.status == BookingStatus.failed;
    return BcubeCard(
      padding: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(BcubeSpacing.md),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      booking.studioName(l10n),
                      style: BcubeTextStyles.headline.copyWith(
                        color: finished ? BcubeColors.textSecondary : BcubeColors.textPrimary,
                      ),
                    ),
                    if (showCustomer)
                      Text(
                        booking.user?.displayName ?? l10n.bookingCustomerDeleted,
                        style: BcubeTextStyles.body.copyWith(color: BcubeColors.accent),
                      ),
                    const SizedBox(height: 4),
                    Text(ViennaTime.formatLongWeekdayDate(booking.start), style: BcubeTextStyles.bodySecondary),
                    Text(
                      l10n.bookingTimeRange(ViennaTime.formatTime(booking.start), ViennaTime.formatTime(booking.end)),
                      style: BcubeTextStyles.bodySecondary,
                    ),
                    const SizedBox(height: BcubeSpacing.sm),
                    BcubeTag(label: booking.status.label(l10n), icon: Icons.circle, color: booking.status.color),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: BcubeColors.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}
