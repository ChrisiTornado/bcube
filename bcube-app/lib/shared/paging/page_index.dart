import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 0-based page of a paged list. A `FutureProvider` that watches it reloads on change; the
/// previous page stays visible meanwhile (render with `PaginationFooter`).
///
/// ```dart
/// final thingsPageIndexProvider = NotifierProvider<PageIndex, int>(PageIndex.new);
/// ```
class PageIndex extends Notifier<int> {
  @override
  int build() => 0;

  void goTo(int page) => state = page < 0 ? 0 : page;
}
