import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/payment.dart';
import '../network/api_client.dart';
import '../network/api_envelope.dart';
import '../network/api_exception.dart';
import '../network/api_providers.dart';

/// `/api/payments` (payment-service). Charging itself happens in Stripe's sheet with the
/// `clientSecret` of the booking; the backend learns the result from Stripe's webhook.
class PaymentRepository {
  PaymentRepository(this._api);

  final ApiClient _api;

  /// Vouchers [userId] can still redeem (e.g. the welcome voucher granted at registration).
  Future<List<Voucher>> getAvailableVouchers(int userId) async {
    final envelope = await _api.get(
      '/api/payments/vouchers/my-available',
      query: {'userId': userId},
      decode: (data) => asJsonList(data, Voucher.fromJson),
    );
    return envelope.data;
  }

  /// What [code] takes off a booking of [minutes] at [hourlyRateCents]. Throws with the
  /// backend's reason (unknown, expired, already used, ...) when it does not apply.
  Future<VoucherPreview> validateVoucher({
    required String code,
    required int userId,
    required int hourlyRateCents,
    required int minutes,
  }) async {
    final envelope = await _api.post(
      '/api/payments/vouchers/validate',
      body: {
        'code': code.trim(),
        'userId': userId,
        'hourlyRateCents': hourlyRateCents,
        // BigDecimal hours; quarter hours are exact in binary (2.25, 2.5, 2.75).
        'durationHours': minutes / 60,
      },
      decode: VoucherPreview.fromData,
    );
    return envelope.data;
  }

  /// After Stripe's SetupIntent succeeded: the backend checks the card's fingerprint against
  /// earlier uses of the voucher and confirms the booking.
  Future<void> confirmCardVerification(int bookingId) async {
    await _api.post('/api/payments/$bookingId/confirm-card-verification', decode: ignoreData);
  }

  /// The payment history of [userId], newest first.
  Future<PageResponse<Payment>> getPaymentsPage({required int userId, required int page, int size = 10}) async {
    final envelope = await _api.get(
      '/api/payments/user/$userId',
      query: {'page': page, 'size': size},
      decode: (data) => PageResponse.fromJson(data, Payment.fromJson),
    );
    return envelope.data;
  }

  /// The payment of a booking, or null when it has none (free booking, deleted payment).
  Future<Payment?> getPaymentForBooking(int bookingId) async {
    try {
      final envelope = await _api.get(
        '/api/payments/booking/$bookingId',
        decode: (data) => Payment.fromJson(asJsonMap(data)),
      );
      return envelope.data;
    } on ApiException catch (error) {
      if (error.kind == ApiErrorKind.notFound) return null;
      rethrow;
    }
  }

  /// Admin: refunds [percent] of what was paid (refunds add up; payment-service caps them at what
  /// is left). The booking stays as it is.
  Future<Payment> refund(int bookingId, int percent) async {
    final envelope = await _api.post(
      '/api/payments/$bookingId/refund',
      body: {'refundPercentage': percent},
      decode: (data) => Payment.fromJson(asJsonMap(data)),
    );
    return envelope.data;
  }

  /// The invoice PDF of a payment (only when [Payment.hasInvoice]).
  Future<Uint8List> downloadInvoice(int paymentId) => _api.getBytes('/api/payments/$paymentId/invoice');

  /// The PDF of a credit note (refund) of a payment.
  Future<Uint8List> downloadCreditNote(int paymentId, int creditNoteId) =>
      _api.getBytes('/api/payments/$paymentId/credit-notes/$creditNoteId');
}

final paymentRepositoryProvider = Provider<PaymentRepository>((ref) => PaymentRepository(ref.watch(apiClientProvider)));
