import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/bookings/booking_repository.dart';
import '../../../core/models/booking.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/rules/rules.dart';
import '../../../core/session/session_controller.dart';
import '../../../core/time/clock.dart';
import 'booking_providers.dart';

/// The door code of one booking, kept on the phone so it works without signal at the door
/// (docs/concepts/zutritt-offline.md). Shown only once the customer checked in, online or here.
@immutable
class DoorPass {
  const DoorPass({
    required this.bookingId,
    required this.studioName,
    required this.start,
    required this.end,
    required this.code,
    this.validFrom,
    this.validUntil,
    this.checkInOpensAt,
    this.codeVisibleFrom,
    this.checkedInAt,
    this.checkedOutAt,
  });

  final int bookingId;
  final String studioName;
  final DateTime start;
  final DateTime end;
  final String code;
  final DateTime? validFrom;
  final DateTime? validUntil;

  /// When check-in opens, as the server's rules said when the pass was kept (no signal later).
  final DateTime? checkInOpensAt;

  /// From when the code is shown, as the server said when the pass was kept.
  final DateTime? codeVisibleFrom;

  /// Whether the code may be shown: from an hour before the start (or once checked in) until the end.
  bool showsCode(DateTime now) =>
      checkedInAt != null ||
      (!now.isBefore(codeVisibleFrom ?? start.subtract(const Duration(hours: 1))) && now.isBefore(end));

  /// Checked in/out on this phone (also without signal); the server may not know yet.
  final DateTime? checkedInAt;
  final DateTime? checkedOutAt;

  DoorPass copyWith({DateTime? checkedInAt, DateTime? checkedOutAt, String? code}) => DoorPass(
    bookingId: bookingId,
    studioName: studioName,
    start: start,
    end: end,
    code: code ?? this.code,
    validFrom: validFrom,
    validUntil: validUntil,
    checkInOpensAt: checkInOpensAt,
    codeVisibleFrom: codeVisibleFrom,
    checkedInAt: checkedInAt ?? this.checkedInAt,
    checkedOutAt: checkedOutAt ?? this.checkedOutAt,
  );

  Map<String, Object?> toJson() => {
    'bookingId': bookingId,
    'studioName': studioName,
    'start': start.toUtc().toIso8601String(),
    'end': end.toUtc().toIso8601String(),
    'code': code,
    'validFrom': validFrom?.toUtc().toIso8601String(),
    'validUntil': validUntil?.toUtc().toIso8601String(),
    'checkInOpensAt': checkInOpensAt?.toUtc().toIso8601String(),
    'codeVisibleFrom': codeVisibleFrom?.toUtc().toIso8601String(),
    'checkedInAt': checkedInAt?.toUtc().toIso8601String(),
    'checkedOutAt': checkedOutAt?.toUtc().toIso8601String(),
  };

  factory DoorPass.fromJson(Map<String, dynamic> json) {
    DateTime? time(String key) => json[key] == null ? null : DateTime.parse(json[key] as String);
    return DoorPass(
      bookingId: json['bookingId'] as int,
      studioName: json['studioName'] as String? ?? '',
      start: DateTime.parse(json['start'] as String),
      end: DateTime.parse(json['end'] as String),
      code: json['code'] as String,
      validFrom: time('validFrom'),
      validUntil: time('validUntil'),
      checkInOpensAt: time('checkInOpensAt'),
      codeVisibleFrom: time('codeVisibleFrom'),
      checkedInAt: time('checkedInAt'),
      checkedOutAt: time('checkedOutAt'),
    );
  }
}

/// A check-in/-out made without signal, waiting to be sent (with its time).
@immutable
class PendingVisit {
  const PendingVisit({required this.bookingId, required this.checkOut, required this.report});

  final int bookingId;
  final bool checkOut;

  /// [ConditionReport.toJson] including `reportedAt`.
  final Map<String, Object?> report;

  Map<String, Object?> toJson() => {'bookingId': bookingId, 'checkOut': checkOut, 'report': report};

  factory PendingVisit.fromJson(Map<String, dynamic> json) => PendingVisit(
    bookingId: json['bookingId'] as int,
    checkOut: json['checkOut'] as bool,
    report: Map<String, Object?>.from(json['report'] as Map),
  );
}

@immutable
class OfflineAccess {
  const OfflineAccess({this.passes = const {}, this.pending = const []});

  final Map<int, DoorPass> passes;
  final List<PendingVisit> pending;

  bool isPending(int bookingId, {required bool checkOut}) =>
      pending.any((visit) => visit.bookingId == bookingId && visit.checkOut == checkOut);

  String encode() => jsonEncode({
    'passes': [for (final pass in passes.values) pass.toJson()],
    'pending': [for (final visit in pending) visit.toJson()],
  });

  factory OfflineAccess.decode(String? raw) {
    if (raw == null || raw.isEmpty) return const OfflineAccess();
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      return OfflineAccess(
        passes: {
          for (final pass in (json['passes'] as List? ?? const []).map(
            (e) => DoorPass.fromJson(e as Map<String, dynamic>),
          ))
            pass.bookingId: pass,
        },
        pending: [
          for (final visit in json['pending'] as List? ?? const [])
            PendingVisit.fromJson(visit as Map<String, dynamic>),
        ],
      );
    } catch (_) {
      return const OfflineAccess();
    }
  }
}

/// Where [OfflineAccess] is kept: a file in the app's own sandbox (photos of a report can be too
/// big for the Keychain). Replaced in tests.
abstract interface class OfflineAccessStore {
  Future<String?> read();
  Future<void> write(String? value);
}

class FileOfflineAccessStore implements OfflineAccessStore {
  Future<File> _file() async => File('${(await getApplicationSupportDirectory()).path}/offline_access.json');

  @override
  Future<String?> read() async {
    final file = await _file();
    return await file.exists() ? file.readAsString() : null;
  }

  @override
  Future<void> write(String? value) async {
    final file = await _file();
    if (value == null) {
      if (await file.exists()) await file.delete();
    } else {
      await file.create(recursive: true);
      await file.writeAsString(value, flush: true);
    }
  }
}

final offlineAccessStoreProvider = Provider<OfflineAccessStore>((ref) => FileOfflineAccessStore());

/// Door passes and unsent visits of the signed-in customer.
class OfflineAccessController extends AsyncNotifier<OfflineAccess> {
  @override
  Future<OfflineAccess> build() async => OfflineAccess.decode(await ref.read(offlineAccessStoreProvider).read());

  OfflineAccess get _current => state.value ?? const OfflineAccess();

  Future<void> _save(OfflineAccess next) async {
    state = AsyncData(next);
    await ref
        .read(offlineAccessStoreProvider)
        .write(next.passes.isEmpty && next.pending.isEmpty ? null : next.encode());
  }

  /// Keeps the code of [booking] (shown or still hidden) for later without signal.
  Future<void> keep(Booking booking) async {
    await future;
    final code = booking.accessCode ?? booking.offlineAccessCode;
    if (code == null) return;
    final old = _current.passes[booking.id];
    final pass = DoorPass(
      bookingId: booking.id,
      studioName: booking.studio?.name ?? old?.studioName ?? '',
      start: booking.start,
      end: booking.end,
      code: code,
      validFrom: booking.accessCodeValidFrom,
      validUntil: booking.accessCodeValidUntil,
      checkInOpensAt:
          booking.checkInOpensAt ??
          ref.read(bookingPolicyProvider).value?.checkInOpensAt(booking.start) ??
          old?.checkInOpensAt,
      codeVisibleFrom: booking.accessCodeVisibleFrom ?? old?.codeVisibleFrom,
      checkedInAt: booking.checkedInAt ?? old?.checkedInAt,
      checkedOutAt: booking.checkedOutAt ?? old?.checkedOutAt,
    );
    if (old != null && old.toJson().toString() == pass.toJson().toString()) return;
    await _save(OfflineAccess(passes: {..._current.passes, booking.id: pass}, pending: _current.pending));
  }

  /// A check-in/-out without signal: remembered with its time and sent later ([flush]).
  Future<void> record(
    int bookingId, {
    required bool checkOut,
    required ConditionReport report,
    required DateTime at,
  }) async {
    await future;
    final pass = _current.passes[bookingId];
    await _save(
      OfflineAccess(
        passes: {
          ..._current.passes,
          if (pass != null) bookingId: checkOut ? pass.copyWith(checkedOutAt: at) : pass.copyWith(checkedInAt: at),
        },
        pending: [
          ..._current.pending,
          PendingVisit(
            bookingId: bookingId,
            checkOut: checkOut,
            report: report.toJson(reportedAt: at),
          ),
        ],
      ),
    );
  }

  /// Sends what waits, oldest first; stops at the first missing signal. A visit the server
  /// refuses (already checked in, too late) is dropped: it cannot succeed later either.
  /// Returns how many were sent.
  Future<int> flush() async {
    await future;
    var sent = 0;
    final repository = ref.read(bookingRepositoryProvider);
    for (final visit in List.of(_current.pending)) {
      try {
        await repository.sendStoredVisit(visit.bookingId, checkOut: visit.checkOut, report: visit.report);
        sent++;
      } on ApiException catch (error) {
        if (error.kind == ApiErrorKind.network || error.kind == ApiErrorKind.server) break;
      }
      await _save(OfflineAccess(passes: _current.passes, pending: [..._current.pending]..remove(visit)));
    }
    return sent;
  }

  /// Drops passes of bookings that are long over (and sent), and everything on sign-out.
  Future<void> prune(DateTime now, {bool all = false}) async {
    await future;
    if (all) return _save(const OfflineAccess());
    final waiting = {for (final visit in _current.pending) visit.bookingId};
    final kept = {
      for (final entry in _current.passes.entries)
        if (waiting.contains(entry.key) || now.isBefore(entry.value.end.add(const Duration(hours: 24))))
          entry.key: entry.value,
    };
    if (kept.length != _current.passes.length) {
      await _save(OfflineAccess(passes: kept, pending: _current.pending));
    }
  }
}

final offlineAccessProvider = AsyncNotifierProvider<OfflineAccessController, OfflineAccess>(
  OfflineAccessController.new,
);

/// Keeps the door passes in step for the signed-in customer (watched by the app root): whenever
/// the bookings are (re)loaded, the codes of the bookings starting soon are fetched and kept,
/// and visits made without signal are sent. Signed out: everything is removed from the phone.
final offlineAccessSyncProvider = Provider<void>((ref) {
  final user = ref.watch(sessionControllerProvider.select((session) => session.value?.user));
  final controller = ref.read(offlineAccessProvider.notifier);
  if (user == null || user.isAdmin) {
    if (user == null && ref.read(sessionControllerProvider).hasValue) {
      unawaited(controller.prune(DateTime.now(), all: true));
    }
    return;
  }
  final bookings = ref.watch(calendarBookingsProvider).value;
  final policy = ref.watch(bookingPolicyProvider).value;
  if (bookings == null || policy == null) return;
  unawaited(_sync(ref, bookings, policy));
});

Future<void> _sync(Ref ref, List<Booking> bookings, BookingPolicy policy) async {
  final controller = ref.read(offlineAccessProvider.notifier);
  final now = ref.read(clockProvider)();
  try {
    if (await controller.flush() > 0 && ref.mounted) {
      // The server knows the check-in/-out now.
      ref
        ..invalidate(bookingsPageProvider)
        ..invalidate(calendarBookingsProvider)
        ..invalidate(bookingProvider);
    }
    final known = (await ref.read(offlineAccessProvider.future)).passes;
    for (final booking in bookings) {
      final soon = !now.isBefore(booking.start.subtract(Duration(hours: policy.accessCodeOfflineHoursBefore)));
      if (booking.status != BookingStatus.confirmed || !soon || !now.isBefore(booking.end)) continue;
      if (known.containsKey(booking.id)) continue;
      await controller.keep(await ref.read(bookingRepositoryProvider).getBooking(booking.id));
    }
    await controller.prune(now);
  } on ApiException {
    // No signal: next time.
  }
}
