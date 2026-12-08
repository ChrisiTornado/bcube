import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/payment.dart';
import '../network/api_client.dart';
import '../network/api_envelope.dart';
import '../network/api_exception.dart';
import '../network/api_providers.dart';
import 'payment_sheet.dart';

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

  /// Lets payment-service check the payment at Stripe and confirm the booking, so a lost webhook
  /// can't hold it up. Best effort: the booking is read right after either way.
  Future<void> syncWithStripe(int bookingId) async {
    await _api.post('/api/payments/$bookingId/sync', decode: ignoreData);
  }

  /// After Stripe's SetupIntent succeeded: the backend checks the card's fingerprint against
  /// earlier uses of the voucher and confirms the booking.
  Future<void> confirmCardVerification(int bookingId) async {
    await _api.post('/api/payments/$bookingId/confirm-card-verification', decode: ignoreData);
  }

  /// The user's saved cards for the sheet; null when there are none to offer (card check,
  /// already paid) or payment-service cannot reach Stripe: the sheet then just takes a new card.
  Future<WalletCustomer?> walletSession(int bookingId) async {
    try {
      final envelope = await _api.post('/api/payments/$bookingId/wallet-session?platform=app', decode: asJsonMap);
      final id = envelope.data['customerId'];
      final secret = envelope.data['customerSessionClientSecret'];
      return id is String && secret is String ? (customerId: id, sessionClientSecret: secret) : null;
    } on ApiException {
      return null;
    }
  }

  /// The signed-in user's saved cards (stored at Stripe).
  Future<List<SavedCard>> getSavedCards() async {
    final envelope = await _api.get(
      '/api/payments/methods',
      decode: (data) => [for (final card in (data as List? ?? const [])) SavedCard.fromJson(asJsonMap(card))],
    );
    return envelope.data;
  }

  Future<void> removeSavedCard(String paymentMethodId) async {
    await _api.delete('/api/payments/methods/${Uri.encodeComponent(paymentMethodId)}', decode: ignoreData);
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
