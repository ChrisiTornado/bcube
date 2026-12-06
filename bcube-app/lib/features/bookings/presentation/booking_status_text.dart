import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../core/models/booking.dart';
import '../../../l10n/app_localizations.dart';

/// Labels as on the web (`booking-status.util.ts`) and a colour per state.
extension BookingStatusText on BookingStatus {
  String label(AppLocalizations l10n) => switch (this) {
    BookingStatus.confirmed => l10n.bookingStatusConfirmed,
    BookingStatus.pending => l10n.bookingStatusPending,
    BookingStatus.done => l10n.bookingStatusDone,
    BookingStatus.cancelled => l10n.bookingStatusCancelled,
    BookingStatus.failed => l10n.bookingStatusFailed,
  };

  Color get color => switch (this) {
    BookingStatus.confirmed => BcubeColors.success,
    BookingStatus.pending => BcubeColors.warning,
    BookingStatus.failed => BcubeColors.danger,
    BookingStatus.done || BookingStatus.cancelled => BcubeColors.textSecondary,
  };
}

extension BookingText on Booking {
  String studioName(AppLocalizations l10n) => studio?.name ?? l10n.bookingStudioDeleted;
}
