import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/admin/admin_voucher_repository.dart';
import '../../../../core/models/payment.dart';
import '../../../../core/network/api_envelope.dart';
import '../../../../shared/paging/page_index.dart';

final adminVouchersPageIndexProvider = NotifierProvider.autoDispose<PageIndex, int>(PageIndex.new);

/// Newest first, a page at a time.
final adminVouchersPageProvider = FutureProvider.autoDispose<PageResponse<Voucher>>(
  (ref) => ref.watch(adminVoucherRepositoryProvider).getVouchersPage(page: ref.watch(adminVouchersPageIndexProvider)),
);
