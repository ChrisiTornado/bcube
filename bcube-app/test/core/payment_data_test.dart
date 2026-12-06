import 'package:app/core/bookings/booking_repository.dart';
import 'package:app/core/models/booking.dart';
import 'package:app/core/models/payment.dart';
import 'package:app/core/network/api_exception.dart';
import 'package:app/core/payments/payment_repository.dart';
import 'package:app/core/time/calendar_date.dart';
import 'package:app/features/payments/application/invoice_sharer.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_http.dart';
import '../helpers/pump_app.dart';
import 'studio_booking_data_test.dart' show studioJson;

/// Shaped like the real `PaymentResponse`.
const paymentJson = {
  'id': 10,
  'bookingId': 77,
  'userId': 1,
  'studioId': 1,
  'hourlyRateCentsSnapshot': 1500,
  'durationHours': 3.00,
  'baseAmountCents': 4500,
  'discountAmountCents': 1000,
  'finalAmountCents': 3500,
  'currency': 'EUR',
  'status': 'SUCCEEDED',
  'clientSecret': null,
  'refundedAmountCents': 0,
  'studioName': 'bcube Studio Hauptbahnhof',
  'bookingDate': '2026-12-05',
  'createdAt': '2026-12-05T19:20:11.5Z',
  'invoiceNumber': 'BC-2026-0001',
};

void main() {
  setUpAll(initAppForTests);

  group('models', () {
    test('Payment from the real response shape', () {
      final payment = Payment.fromJson(paymentJson);
      expect(payment.status, PaymentStatus.succeeded);
      expect(payment.finalAmountCents, 3500);
      expect(payment.bookingDate, CalendarDate(2026, 12, 5));
      expect(payment.hasInvoice, isTrue);
    });

    test('unknown status and empty invoice number do not break the list', () {
      final payment = Payment.fromJson({...paymentJson, 'status': 'ON_HOLD', 'invoiceNumber': ''});
      expect(payment.status, PaymentStatus.unknown);
      expect(payment.hasInvoice, isFalse);
    });

    test('Voucher and preview', () {
      final voucher = Voucher.fromJson({
        'id': 3,
        'code': 'WELCOME-AB12',
        'name': 'Willkommensgutschein',
        'discountType': 'FREE_HOURS',
        'discountPercentage': null,
        'discountAmountCents': null,
        'discountHours': 3.00,
        'expiresAt': '2027-01-04T00:00:00Z',
        'active': true,
        'requiresCardVerification': true,
      });
      expect(voucher.discountType, DiscountType.freeHours);
      expect(voucher.requiresCardVerification, isTrue);
      final preview = VoucherPreview.fromJson({
        'code': 'WELCOME-AB12',
        'discountAmountCents': 4500,
        'baseAmountCents': 4500,
        'finalAmountCents': 0,
      });
      expect(preview.finalAmountCents, 0);
    });

    test('invoice file name keeps only safe characters', () {
      expect(invoiceFileName(10, 'BC-2026-0001'), 'Rechnung-BC-2026-0001.pdf');
      expect(invoiceFileName(10, 'BC/2026 01'), 'Rechnung-BC_2026_01.pdf');
      expect(invoiceFileName(10, null), 'Rechnung-10.pdf');
    });
  });

  group('PaymentRepository requests', () {
    test('validate voucher: trimmed code and hours as a decimal', () async {
      final http = FakeHttpAdapter({
        'POST /api/payments/vouchers/validate': okResponse({
          'code': 'MINUS10',
          'discountAmountCents': 1000,
          'baseAmountCents': 3375,
          'finalAmountCents': 2375,
        }),
      });
      final preview = await PaymentRepository(fakeApiClient(http))
          .validateVoucher(code: ' MINUS10 ', userId: 1, hourlyRateCents: 1500, minutes: 135);
      expect(http.lastBody, {'code': 'MINUS10', 'userId': 1, 'hourlyRateCents': 1500, 'durationHours': 2.25});
      expect(preview.finalAmountCents, 2375);
    });

    test('available vouchers, history page, card check', () async {
      final http = FakeHttpAdapter({
        'GET /api/payments/vouchers/my-available': okResponse([]),
        'GET /api/payments/user/1': okResponse({
          'content': [paymentJson],
          'totalPages': 3,
          'last': false,
        }),
        'POST /api/payments/77/confirm-card-verification': okResponse(null),
      });
      final repository = PaymentRepository(fakeApiClient(http));

      expect(await repository.getAvailableVouchers(1), isEmpty);
      expect(http.last.queryParameters, {'userId': 1});

      final page = await repository.getPaymentsPage(userId: 1, page: 2, size: 10);
      expect(http.last.queryParameters, {'page': 2, 'size': 10});
      expect(page.content.single.id, 10);

      await repository.confirmCardVerification(77);
      expect(http.last.path, '/api/payments/77/confirm-card-verification');
    });

    test('invoice: raw bytes; an error keeps the backend message', () async {
      final ok = FakeHttpAdapter({'GET /api/payments/10/invoice': (status: 200, body: '%PDF-1.7')});
      final pdf = await PaymentRepository(fakeApiClient(ok)).downloadInvoice(10);
      expect(String.fromCharCodes(pdf), '%PDF-1.7');

      final missing = FakeHttpAdapter({
        'GET /api/payments/10/invoice': errorResponse(400, 'Für diese Zahlung liegt noch keine Rechnung vor'),
      });
      await expectLater(
        PaymentRepository(fakeApiClient(missing)).downloadInvoice(10),
        throwsA(
          isA<ApiException>().having(
            (error) => error.serverMessage,
            'message',
            'Für diese Zahlung liegt noch keine Rechnung vor',
          ),
        ),
      );
    });
  });

  test('BookingRepository.getBooking', () async {
    final http = FakeHttpAdapter({
      'GET /api/bookings/77': okResponse({
        'id': 77,
        'studio': studioJson,
        'date': '2026-12-05',
        'startTime': '2026-12-05T19:30:00Z',
        'endTime': '2026-12-05T22:30:00Z',
        'status': 'CONFIRMED',
        'accessCode': '123456',
      }),
    });
    final booking = await BookingRepository(fakeApiClient(http)).getBooking(77);
    expect(booking.status, BookingStatus.confirmed);
    expect(booking.accessCode, '123456');
  });
}
