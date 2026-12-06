import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/admin/admin_user_repository.dart';
import '../../../../core/models/user.dart';
import '../../../../core/network/api_envelope.dart';
import '../../../../core/users/user_repository.dart';
import '../../../../shared/paging/page_index.dart';
import '../../../bookings/application/booking_providers.dart';

final adminUsersPageIndexProvider = NotifierProvider<PageIndex, int>(PageIndex.new);

final adminUsersPageProvider = FutureProvider<PageResponse<User>>(
  (ref) => ref.watch(adminUserRepositoryProvider).getUsersPage(page: ref.watch(adminUsersPageIndexProvider)),
);

/// One user, freshly loaded for editing.
final adminUserProvider = FutureProvider.autoDispose.family<User, int>(
  (ref, id) => ref.watch(userRepositoryProvider).getUser(id),
);

/// After saving or deleting: the list, the edited user and the names in the bookings filter.
void refreshAdminUsers(WidgetRef ref) {
  ref.invalidate(adminUsersPageProvider);
  ref.invalidate(adminUserProvider);
  ref.invalidate(adminUserNamesProvider);
}
