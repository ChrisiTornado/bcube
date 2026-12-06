import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/payment.dart';
import '../network/api_client.dart';
import '../network/api_envelope.dart';
import '../network/api_providers.dart';

/// What a new voucher takes off; exactly one value, matching its type (the backend does not
/// check that, so the form does).
sealed class VoucherDiscount {
  const VoucherDiscount();

  DiscountType get type;
  Map<String, Object> get json;
}

class PercentageDiscount extends VoucherDiscount {
  const PercentageDiscount(this.percent);

  final int percent;

  @override
  DiscountType get type => DiscountType.percentage;

  @override
  Map<String, Object> get json => {'discountPercentage': percent};
}

class FixedAmountDiscount extends VoucherDiscount {
  const FixedAmountDiscount(this.cents);

  final int cents;

  @override
  DiscountType get type => DiscountType.fixedAmount;

  @override
  Map<String, Object> get json => {'discountAmountCents': cents};
}

class FreeHoursDiscount extends VoucherDiscount {
  const FreeHoursDiscount(this.hours);

  final double hours;

  @override
  DiscountType get type => DiscountType.freeHours;

  @override
  Map<String, Object> get json => {'discountHours': hours};
}

/// `/api/admin/payments/vouchers` (payment-service, ROLE_ADMIN). There is no editing: a voucher
/// is created and later deactivated.
class AdminVoucherRepository {
  AdminVoucherRepository(this._api);

  final ApiClient _api;

  /// Newest first.
  Future<PageResponse<Voucher>> getVouchersPage({required int page, int size = 20}) async {
    final envelope = await _api.get(
      '/api/admin/payments/vouchers',
      query: {'page': page, 'size': size},
      decode: (data) => PageResponse.fromJson(data, Voucher.fromJson),
    );
    return envelope.data;
  }

  Future<Voucher> createVoucher({
    required String code,
    required String name,
    required VoucherDiscount discount,
    required int maxRedemptionsPerUser,
    int? maxRedemptionsTotal,
    DateTime? expiresAt,
    required bool requiresCardVerification,
  }) async {
    final envelope = await _api.post(
      '/api/admin/payments/vouchers',
      body: {
        'code': code.trim().toUpperCase(),
        'name': name.trim(),
        'discountType': discount.type.json,
        ...discount.json,
        'maxRedemptionsPerUser': maxRedemptionsPerUser,
        'maxRedemptionsTotal': ?maxRedemptionsTotal,
        'expiresAt': ?expiresAt?.toUtc().toIso8601String(),
        'requiresCardVerification': requiresCardVerification,
      },
      decode: (data) => Voucher.fromJson(asJsonMap(data)),
    );
    return envelope.data;
  }

  Future<Voucher> deactivate(int id) async {
    final envelope = await _api.patch(
      '/api/admin/payments/vouchers/$id/deactivate',
      decode: (data) => Voucher.fromJson(asJsonMap(data)),
    );
    return envelope.data;
  }
}

final adminVoucherRepositoryProvider = Provider<AdminVoucherRepository>(
  (ref) => AdminVoucherRepository(ref.watch(apiClientProvider)),
);
