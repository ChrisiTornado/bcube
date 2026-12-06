import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/payment.dart';
import '../../../core/network/api_envelope.dart';
import '../../../core/payments/payment_repository.dart';
import '../../../core/session/session_controller.dart';
import '../../../shared/paging/page_index.dart';

const paymentsPageSize = 10;

final paymentsPageIndexProvider = NotifierProvider.autoDispose<PageIndex, int>(PageIndex.new);

/// The signed-in user's payments, newest first, a page at a time.
final paymentsPageProvider = FutureProvider.autoDispose<PageResponse<Payment>>((ref) async {
  final userId = ref.watch(sessionControllerProvider.select((session) => session.value?.user.id));
  if (userId == null) return const PageResponse(content: [], totalPages: 0);
  final page = ref.watch(paymentsPageIndexProvider);
  return ref.watch(paymentRepositoryProvider).getPaymentsPage(userId: userId, page: page, size: paymentsPageSize);
});

/// Vouchers the signed-in user can redeem, offered as chips in the checkout. A failed lookup
/// gives an empty list: typing a code still works (same as the web app).
final availableVouchersProvider = FutureProvider.autoDispose<List<Voucher>>((ref) async {
  final userId = ref.watch(sessionControllerProvider.select((session) => session.value?.user.id));
  if (userId == null) return const [];
  try {
    return await ref.watch(paymentRepositoryProvider).getAvailableVouchers(userId);
  } on Exception {
    return const [];
  }
});
