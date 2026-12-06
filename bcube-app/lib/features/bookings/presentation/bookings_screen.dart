import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../app/theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/async_value_view.dart';
import '../../../shared/widgets/screens.dart';
import '../../../shared/widgets/states.dart';
import '../application/booking_providers.dart';
import 'widgets/booking_card.dart';

/// "Buchungen" tab: the user's bookings, latest appointment first (web: bookings view).
class BookingsScreen extends ConsumerWidget {
  const BookingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final value = ref.watch(bookingsPageProvider);
    final pageIndex = ref.watch(bookingsPageIndexProvider);

    return TabPage(
      title: l10n.tabBookings,
      child: AsyncValueView(
        value: value,
        loadingMessage: l10n.bookingsLoading,
        onRetry: () => ref.invalidate(bookingsPageProvider),
        data: (page) => RefreshIndicator(
          onRefresh: () => ref.refresh(bookingsPageProvider.future),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(BcubeSpacing.md, BcubeSpacing.xs, BcubeSpacing.md, BcubeSpacing.xl),
            children: [
              if (page.content.isEmpty)
                EmptyStateCard(
                  title: l10n.bookingsEmptyTitle,
                  message: l10n.bookingsEmptyMessage,
                  actionLabel: l10n.bookingsEmptyAction,
                  onAction: () => context.go(AppRoutes.studios),
                )
              else
                for (final booking in page.content) ...[
                  BookingCard(booking: booking, onTap: () => context.go(AppRoutes.bookingDetail(booking.id))),
                  const SizedBox(height: BcubeSpacing.md),
                ],
              PaginationFooter(
                currentPage: pageIndex,
                totalPages: page.totalPages,
                loading: value.isLoading,
                onPrevious: () => ref.read(bookingsPageIndexProvider.notifier).goTo(pageIndex - 1),
                onNext: () => ref.read(bookingsPageIndexProvider.notifier).goTo(pageIndex + 1),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
