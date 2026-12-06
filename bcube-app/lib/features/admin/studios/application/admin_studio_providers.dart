import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../bookings/application/booking_providers.dart';
import '../../../map/application/map_providers.dart';
import '../../../studios/application/studio_providers.dart';

/// After creating, saving or deleting a studio: every list and detail that shows studios.
void refreshStudios(WidgetRef ref) {
  ref.invalidate(studiosPageProvider);
  ref.invalidate(studioProvider);
  ref.invalidate(mapStudiosProvider);
  ref.invalidate(bookingFilterStudiosProvider);
}
