import 'package:app/core/bookings/booking_repository.dart';
import 'package:app/core/models/booking.dart';
import 'package:app/core/models/studio.dart';
import 'package:app/core/network/api_envelope.dart';
import 'package:app/core/studios/studio_repository.dart';
import 'package:app/core/time/calendar_date.dart';
import 'package:app/core/time/clock.dart';
import 'package:app/core/config/api_base_url.dart';
import 'package:app/core/models/user.dart';
import 'package:app/core/network/api_exception.dart';
import 'package:app/core/session/session.dart';
import 'package:app/core/session/session_storage.dart';
import 'package:app/core/users/user_repository.dart';
import 'package:app/features/auth/data/auth_repository.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class InMemorySessionStorage implements SessionStorage {
  InMemorySessionStorage([this.session]);

  Session? session;

  @override
  Future<Session?> read() async => session;

  @override
  Future<void> write(Session value) async => session = value;

  @override
  Future<void> clear() async => session = null;
}

class MockUserRepository extends Mock implements UserRepository {}

class MockAuthRepository extends Mock implements AuthRepository {}

const testUser = User(
  id: 1,
  email: 'max@bcube.at',
  role: UserRole.user,
  firstName: 'Max',
  lastName: 'Muster',
  phone: '+43 660 1234567',
);
const testAdmin = User(
  id: 2,
  email: 'admin@bcube.at',
  role: UserRole.admin,
  firstName: 'Ada',
  lastName: 'Admin',
  phone: '+43 1 234567',
);

/// What a first Google sign-in typically gives: no phone.
const googleUser = User(id: 3, email: 'gina@gmail.com', role: UserRole.user, firstName: 'Gina', lastName: 'Google');

const unauthorized = ApiException(ApiErrorKind.unauthorized, statusCode: 401);
const offline = ApiException(ApiErrorKind.network);

/// Provider overrides for a test app. `installed: false` simulates the first start after install.
Future<List<Override>> testOverrides({
  required InMemorySessionStorage storage,
  UserRepository? users,
  AuthRepository? auth,
  FakeStudioRepository? studios,
  FakeBookingRepository? bookings,
  DateTime? now,
  bool installed = true,
}) async {
  SharedPreferences.setMockInitialValues({if (installed) 'bcube.installed': true});
  final prefs = await SharedPreferences.getInstance();
  return [
    sharedPreferencesProvider.overrideWithValue(prefs),
    sessionStorageProvider.overrideWithValue(storage),
    userRepositoryProvider.overrideWithValue(users ?? MockUserRepository()),
    if (auth != null) authRepositoryProvider.overrideWithValue(auth),
    studioRepositoryProvider.overrideWithValue(studios ?? FakeStudioRepository()),
    bookingRepositoryProvider.overrideWithValue(bookings ?? FakeBookingRepository()),
    if (now != null) clockProvider.overrideWithValue(() => now),
  ];
}

/// Studios from a list, [pageSize] per page.
class FakeStudioRepository implements StudioRepository {
  FakeStudioRepository([this.studios = const [], this.pageSize = 10]);

  final List<Studio> studios;
  final int pageSize;
  final List<int> requestedPages = [];

  @override
  Future<PageResponse<Studio>> getStudiosPage({required int page, int size = 10}) async {
    requestedPages.add(page);
    final pages = (studios.length / pageSize).ceil();
    return PageResponse(
      content: studios.skip(page * pageSize).take(pageSize).toList(),
      totalPages: pages,
      last: page >= pages - 1,
    );
  }

  @override
  Future<Studio> getStudio(int id) async =>
      studios.firstWhere((studio) => studio.id == id, orElse: () => throw const ApiException(ApiErrorKind.notFound));
}

/// Occupied slots per studio; createBooking answers with [createAnswer] (or throws [createError])
/// and records the request.
class FakeBookingRepository implements BookingRepository {
  FakeBookingRepository({this.slots = const {}, this.createAnswer, this.createError});

  final Map<int, List<BookedSlot>> slots;
  BookingDetails Function(Studio studio, CalendarDate date, int start, int end)? createAnswer;
  Exception? createError;
  final List<({int studioId, CalendarDate date, int start, int end})> created = [];
  final List<int> cancelled = [];

  @override
  Future<List<BookedSlot>> getBookedSlots(int studioId) async => slots[studioId] ?? const [];

  @override
  Future<({BookingDetails booking, String message})> createBooking({
    required User user,
    required Studio studio,
    required CalendarDate date,
    required int startMinutes,
    required int endMinutes,
    String? voucherCode,
  }) async {
    created.add((studioId: studio.id, date: date, start: startMinutes, end: endMinutes));
    final error = createError;
    if (error != null) throw error;
    final booking =
        createAnswer?.call(studio, date, startMinutes, endMinutes) ??
        BookingDetails(
          id: 99,
          studio: studio,
          date: date,
          start: date.atMinutes(startMinutes),
          end: date.atMinutes(endMinutes),
          status: BookingStatus.confirmed,
        );
    return (booking: booking, message: '${studio.name} erfolgreich gebucht');
  }

  @override
  Future<String> cancelBooking(int id) async {
    cancelled.add(id);
    return 'Buchung storniert';
  }
}
