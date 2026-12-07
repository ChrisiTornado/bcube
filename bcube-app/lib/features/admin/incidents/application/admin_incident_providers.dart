import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/admin/admin_incident_repository.dart';
import '../../../../core/models/incident.dart';
import '../../../../core/network/api_envelope.dart';
import '../../../../shared/paging/page_index.dart';

final adminIncidentsPageIndexProvider = NotifierProvider.autoDispose<PageIndex, int>(PageIndex.new);

/// The status chip on the list: null = all.
final adminIncidentsFilterProvider = NotifierProvider.autoDispose<IncidentFilter, IncidentStatus?>(IncidentFilter.new);

class IncidentFilter extends Notifier<IncidentStatus?> {
  @override
  IncidentStatus? build() => IncidentStatus.open;

  void select(IncidentStatus? status) => state = status;
}

final adminIncidentsPageProvider = FutureProvider.autoDispose<PageResponse<Incident>>(
  (ref) => ref
      .watch(adminIncidentRepositoryProvider)
      .getIncidentsPage(
        page: ref.watch(adminIncidentsPageIndexProvider),
        status: ref.watch(adminIncidentsFilterProvider),
      ),
);

final adminIncidentProvider = FutureProvider.autoDispose.family<Incident, int>(
  (ref, id) => ref.watch(adminIncidentRepositoryProvider).getIncident(id),
);

/// For the "Meldungen" entry in the admin settings; 0 when it cannot be loaded.
final adminUnresolvedIncidentsProvider = FutureProvider.autoDispose<int>((ref) async {
  try {
    return await ref.watch(adminIncidentRepositoryProvider).getUnresolvedCount();
  } on Exception {
    return 0;
  }
});
