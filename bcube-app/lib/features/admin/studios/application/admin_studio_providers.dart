import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/admin/admin_studio_repository.dart';
import '../../../../core/models/studio.dart';
import '../../../../core/network/api_envelope.dart';
import '../../../../shared/paging/page_index.dart';

import '../../../bookings/application/booking_providers.dart';
import '../../../map/application/map_providers.dart';
import '../../../studios/application/studio_providers.dart';

final adminStudiosPageIndexProvider = NotifierProvider<PageIndex, int>(PageIndex.new);

/// Every cube for the admin "Cubes" tab, inactive ones included.
final adminStudiosPageProvider = FutureProvider<PageResponse<Studio>>(
  (ref) => ref
      .watch(adminStudioRepositoryProvider)
      .getStudiosPage(page: ref.watch(adminStudiosPageIndexProvider), size: studiosPageSize),
);

/// After creating, saving or deleting a studio: every list and detail that shows studios.
void refreshStudios(WidgetRef ref) {
  ref.invalidate(studiosPageProvider);
  ref.invalidate(adminStudiosPageProvider);
  ref.invalidate(studioProvider);
  ref.invalidate(mapStudiosProvider);
  ref.invalidate(bookingFilterStudiosProvider);
}
