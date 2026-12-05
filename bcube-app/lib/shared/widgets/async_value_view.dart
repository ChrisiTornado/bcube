import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/network/api_error_text.dart';
import '../../l10n/app_localizations.dart';
import 'states.dart';

/// The one way screens render an [AsyncValue]: spinner card while loading, error card with the
/// backend message and a retry button on failure, [data] otherwise.
///
/// While a refresh is running and old data exists, the old data stays visible (Riverpod keeps
/// it), so lists do not flash a spinner on pull-to-refresh or paging.
class AsyncValueView<T> extends StatelessWidget {
  const AsyncValueView({
    super.key,
    required this.value,
    required this.data,
    this.onRetry,
    this.loadingMessage,
    this.errorTitle,
  });

  final AsyncValue<T> value;
  final Widget Function(T data) data;
  final VoidCallback? onRetry;
  final String? loadingMessage;
  final String? errorTitle;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return value.when(
      skipLoadingOnRefresh: true,
      skipLoadingOnReload: true,
      data: data,
      loading: () => BcubeLoadingView(message: loadingMessage ?? l10n.loading),
      error: (error, _) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(BcubeSpacing.lg),
          child: EmptyStateCard(
            title: errorTitle ?? l10n.errorTitle,
            message: error.describe(l10n),
            actionLabel: onRetry == null ? null : l10n.retry,
            onAction: onRetry,
          ),
        ),
      ),
    );
  }
}
