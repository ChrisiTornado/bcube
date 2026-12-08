import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../network/api_client.dart';
import '../network/api_envelope.dart';
import '../network/api_providers.dart';
import '../../shared/paging/page_index.dart';
import '../models/booking.dart' show parseInstant;

/// A lock as access-service sees it (Nuki's state plus our codes), with the cubes that use it.
class LockStatus {
  const LockStatus({
    required this.smartlockId,
    required this.known,
    required this.activeCodes,
    required this.pendingRemovals,
    required this.failedRemovals,
    required this.cubes,
    this.name,
    this.state,
    this.online,
    this.batteryCritical,
    this.batteryCharge,
    this.doorOpen,
  });

  factory LockStatus.fromJson(Map<String, dynamic> json) => LockStatus(
    smartlockId: (json['smartlockId'] as num).toInt(),
    name: json['name'] as String?,
    known: json['known'] as bool? ?? false,
    state: json['state'] as String?,
    online: json['online'] as bool?,
    batteryCritical: json['batteryCritical'] as bool?,
    batteryCharge: (json['batteryCharge'] as num?)?.toInt(),
    doorOpen: json['doorOpen'] as bool?,
    activeCodes: (json['activeCodes'] as num?)?.toInt() ?? 0,
    pendingRemovals: (json['pendingRemovals'] as num?)?.toInt() ?? 0,
    failedRemovals: (json['failedRemovals'] as num?)?.toInt() ?? 0,
    cubes: [
      for (final cube in (json['cubes'] as List? ?? const []))
        (
          id: ((cube as Map)['id'] as num).toInt(),
          name: cube['name'] as String? ?? '',
          active: cube['active'] as bool? ?? true,
        ),
    ],
  );

  final int smartlockId;

  /// The name in the Nuki app; null when Nuki doesn't know the lock (or in mock mode).
  final String? name;

  /// False: Nuki doesn't know this id (a typo in a cube, or a lock of another account).
  final bool known;
  final String? state;
  final bool? online;
  final bool? batteryCritical;
  final int? batteryCharge;
  final bool? doorOpen;
  final int activeCodes;
  final int pendingRemovals;
  final int failedRemovals;
  final List<({int id, String name, bool active})> cubes;
}

class LockOverview {
  const LockOverview({required this.mock, required this.nukiReachable, required this.locks});

  factory LockOverview.fromJson(Map<String, dynamic> json) => LockOverview(
    mock: json['mock'] as bool? ?? false,
    nukiReachable: json['nukiReachable'] as bool? ?? false,
    locks: [for (final lock in (json['locks'] as List? ?? const [])) LockStatus.fromJson(asJsonMap(lock))],
  );

  /// Nuki is switched off (nuki.mock-enabled): no lock is called.
  final bool mock;
  final bool nukiReachable;
  final List<LockStatus> locks;
}

/// One admin change (user-service's audit log).
class AuditEntry {
  const AuditEntry({
    required this.id,
    required this.createdAt,
    required this.action,
    required this.targetType,
    required this.summary,
    this.actorId,
    this.actorName,
  });

  factory AuditEntry.fromJson(Map<String, dynamic> json) => AuditEntry(
    id: (json['id'] as num).toInt(),
    createdAt: parseInstant(json['createdAt']),
    actorId: (json['actorId'] as num?)?.toInt(),
    actorName: json['actorName'] as String?,
    action: json['action'] as String? ?? '',
    targetType: json['targetType'] as String? ?? '',
    summary: json['summary'] as String? ?? '',
  );

  final int id;
  final DateTime createdAt;
  final int? actorId;
  final String? actorName;
  final String action;
  final String targetType;
  final String summary;
}

/// The admin's operations pages: locks (studio-service) and the audit log (user-service).
class AdminOpsRepository {
  AdminOpsRepository(this._api);

  final ApiClient _api;

  Future<LockOverview> getLocks() async {
    final envelope = await _api.get(
      '/api/admin/studios/locks',
      decode: (data) => LockOverview.fromJson(asJsonMap(data)),
    );
    return envelope.data;
  }

  /// Opens the lock's door now (someone is outside and the code does not work); the reason goes
  /// into the audit log. Returns the server's message; [mock] when Nuki is switched off.
  Future<({bool mock, String message})> openLock(int smartlockId, String reason) async {
    final envelope = await _api.post(
      '/api/admin/studios/locks/$smartlockId/open',
      body: {'reason': reason},
      decode: (data) => asJsonMap(data)['mock'] == true,
    );
    return (mock: envelope.data, message: envelope.message);
  }

  Future<PageResponse<AuditEntry>> getAuditPage({required int page, int size = 20}) async {
    final envelope = await _api.get(
      '/api/admin/audit',
      query: {'page': page, 'size': size},
      decode: (data) => PageResponse.fromJson(data, AuditEntry.fromJson),
    );
    return envelope.data;
  }
}

final adminOpsRepositoryProvider = Provider<AdminOpsRepository>(
  (ref) => AdminOpsRepository(ref.watch(apiClientProvider)),
);

final adminLocksProvider = FutureProvider.autoDispose<LockOverview>(
  (ref) => ref.watch(adminOpsRepositoryProvider).getLocks(),
);

final adminAuditPageIndexProvider = NotifierProvider.autoDispose<PageIndex, int>(PageIndex.new);

final adminAuditPageProvider = FutureProvider.autoDispose<PageResponse<AuditEntry>>(
  (ref) => ref.watch(adminOpsRepositoryProvider).getAuditPage(page: ref.watch(adminAuditPageIndexProvider)),
);
