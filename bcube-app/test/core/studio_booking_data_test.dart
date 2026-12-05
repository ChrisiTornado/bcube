import 'package:app/core/bookings/booking_repository.dart';
import 'package:app/core/models/booking.dart';
import 'package:app/core/models/studio.dart';
import 'package:app/core/network/api_exception.dart';
import 'package:app/core/studios/studio_repository.dart';
import 'package:app/core/time/calendar_date.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_http.dart';
import '../helpers/fakes.dart';
import '../helpers/pump_app.dart';

/// Shaped like the real `StudioResponse` (base64 fields shortened).
const studioJson = {
  'id': 1,
  'smartlockId': 7,
  'name': 'bcube Studio Hauptbahnhof',
  'description': 'Unser **Flaggschiff**',
  'street': 'Alfred-Adler-Straße 55',
  'plz': 1100,
  'city': 'Wien',
  'country': 'Österreich',
  'latitude': 48.1851,
  'longitude': 16.3795,
  'imageBase64': 'data:image/jpeg;base64,AAAA',
  'imageGalleryBase64': ['data:image/jpeg;base64,AAAA'],
  'isActive': true,
  'active': true,
  'createdAt': '2026-11-07T13:51:58.147092Z',
  'hourlyRateCents': 1500,
  'thumbnailUrl': '/api/studios/1/images/0?size=thumb&v=a',
  'imageUrls': ['/api/studios/1/images/0?size=full&v=a', '/api/studios/1/images/1?size=full&v=b'],
};

void main() {
  setUpAll(initAppForTests);

  test('Studio from the real response shape', () {
    final studio = Studio.fromJson(studioJson);
    expect(studio.address, 'Alfred-Adler-Straße 55, 1100 Wien');
    expect(studio.hourlyRateCents, 1500);
    expect(studio.imageUrls, hasLength(2));
    expect(studio.hasCoordinates, isTrue);
    expect(Studio.fromJson({'id': 2, 'name': 'Minimal'}).address, '');
  });

  test('BookedSlot: Vienna date and UTC instants', () {
    final slot = BookedSlot.fromJson({
      'date': '2026-12-10',
      'startTime': '2026-12-10T09:00:00Z',
      'endTime': '2026-12-10T11:30:00Z',
      'status': 'PENDING',
    });
    expect(slot.date, CalendarDate(2026, 12, 10));
    expect(slot.timeLabel, isNot(contains('09:00')), reason: 'shown in Vienna time');
    expect(slot.duration, const Duration(hours: 2, minutes: 30));
    expect(slot.status.isBlocking, isTrue);
    expect(
      () => BookedSlot.fromJson({'date': '2026-12-10', 'startTime': '10:00', 'endTime': 'x', 'status': 'DONE'}),
      throwsFormatException,
    );
  });

  group('repositories', () {
    late FakeHttpAdapter http;

    final bookingJson = {
      'id': 42,
      'user': {'id': 1, 'email': 'max@bcube.at', 'isAdmin': false},
      'studio': studioJson,
      'date': '2026-12-10',
      'startTime': '2026-12-10T11:00:00Z',
      'endTime': '2026-12-10T14:00:00Z',
      'status': 'PENDING',
      'createdAt': '2026-12-05T10:00:00Z',
      'accessCode': null,
      'clientSecret': 'pi_123_secret_456',
      'amountDueCents': 4500,
    };

    setUp(() {
      http = FakeHttpAdapter({
        'GET /api/studios/page': okResponse({
          'content': [studioJson],
          'totalPages': 3,
          'number': 0,
          'last': false,
        }),
        'GET /api/bookings/studio/1/slots': okResponse([
          {
            'date': '2026-12-10',
            'startTime': '2026-12-10T09:00:00Z',
            'endTime': '2026-12-10T10:00:00Z',
            'status': 'CONFIRMED',
          },
        ]),
        'POST /api/bookings': okResponse(bookingJson, message: 'bcube Studio Hauptbahnhof erfolgreich gebucht'),
        'DELETE /api/bookings/42': okResponse(null, message: 'Buchung storniert'),
      });
    });

    test('studios page sends page and size', () async {
      final page = await StudioRepository(fakeApiClient(http, sessionToken: 't')).getStudiosPage(page: 2, size: 8);
      expect(http.last.queryParameters, {'page': 2, 'size': 8});
      expect(page.content.single.name, 'bcube Studio Hauptbahnhof');
      expect(page.isLastPage(0), isFalse);
    });

    test('slots are public: no token even when signed in', () async {
      final slots = await BookingRepository(fakeApiClient(http, sessionToken: 't')).getBookedSlots(1);
      expect(http.last.headers.containsKey('Authorization'), isFalse);
      expect(slots.single.status, BookingStatus.confirmed);
    });

    test('create sends the backend formats incl. the smart lock and returns the payment state', () async {
      final repository = BookingRepository(fakeApiClient(http, sessionToken: 't'));
      final result = await repository.createBooking(
        user: testUser,
        studio: Studio.fromJson(studioJson),
        date: CalendarDate(2026, 12, 10),
        startMinutes: 12 * 60,
        endMinutes: 15 * 60,
        voucherCode: '  ',
      );
      expect(http.lastBody, {
        'userID': 1,
        'studioID': 1,
        'smartlockID': 7,
        'date': '10.12.2026',
        'startTime': '12:00',
        'endTime': '15:00',
      });
      expect(result.message, 'bcube Studio Hauptbahnhof erfolgreich gebucht');
      expect(result.booking.needsPayment, isTrue);
      expect(result.booking.amountDueCents, 4500);
      expect(result.booking.timeLabel, '12:00 – 15:00');

      await repository.createBooking(
        user: testUser,
        studio: Studio.fromJson(studioJson),
        date: CalendarDate(2026, 12, 10),
        startMinutes: 9 * 60 + 45,
        endMinutes: 10 * 60,
        voucherCode: ' WELCOME ',
      );
      expect((http.lastBody! as Map)['voucherCode'], 'WELCOME');
      expect((http.lastBody! as Map)['startTime'], '09:45');
    });

    test('an overlap answer surfaces the backend message', () async {
      http.routes['POST /api/bookings'] = errorResponse(
        400,
        'Der gewählte Zeitraum überschneidet sich mit einer bestehenden Buchung',
      );
      await expectLater(
        BookingRepository(fakeApiClient(http)).createBooking(
          user: testUser,
          studio: Studio.fromJson(studioJson),
          date: CalendarDate(2026, 12, 10),
          startMinutes: 600,
          endMinutes: 660,
        ),
        throwsA(isA<ApiException>().having((e) => e.serverMessage, 'message', contains('überschneidet'))),
      );
    });

    test('cancel returns the backend message', () async {
      expect(await BookingRepository(fakeApiClient(http)).cancelBooking(42), 'Buchung storniert');
    });
  });
}
