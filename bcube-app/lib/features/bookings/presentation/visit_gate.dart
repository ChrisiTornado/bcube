import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../core/bookings/booking_repository.dart';
import '../../../core/session/session_controller.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/bcube_background.dart';
import '../application/booking_providers.dart';
import '../application/offline_access.dart';
import 'condition_report_screen.dart';

const _pollEvery = Duration(seconds: 15);

/// Lies around the customer's app and asks the server whether a check-in (the code was entered at
/// the door) or a check-out (the time is up) is due. If so, the report covers everything and stays
/// until it is sent: no close button, and back does nothing.
class VisitGate extends ConsumerStatefulWidget {
  const VisitGate({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<VisitGate> createState() => _VisitGateState();
}

class _VisitGateState extends ConsumerState<VisitGate> with WidgetsBindingObserver {
  Timer? _timer;
  DueVisit? _due;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(_pollEvery, (_) => _check());
    _check();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _check();
  }

  Future<void> _check() async {
    final user = ref.read(sessionControllerProvider).value?.user;
    DueVisit? due;
    if (user != null && !user.isAdmin) {
      try {
        due = await ref.read(bookingRepositoryProvider).getDueVisit();
      } on Object {
        // No signal or signed out meanwhile: keep what is shown, the next round tries again.
        return;
      }
      // Done on this phone without signal and not yet sent: not asked again.
      final offline = ref.read(offlineAccessProvider).value;
      final waiting = due != null && (offline?.isPending(due.bookingId, checkOut: due.checkOut) ?? false);
      if (waiting) due = null;
    }
    if (mounted && (due?.bookingId != _due?.bookingId || due?.checkOut != _due?.checkOut)) {
      setState(() => _due = due);
    }
  }

  void _done() {
    refreshBookings(ref);
    setState(() => _due = null);
  }

  /// Back stays on the report; only something opened on top of it (the photo sheet) closes.
  Future<bool> _onBack() async {
    final root = Navigator.of(context, rootNavigator: true);
    if (root.canPop()) root.pop();
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final due = _due;
    return Stack(
      fit: StackFit.expand,
      children: [
        ExcludeSemantics(excluding: due != null, child: widget.child),
        if (due != null)
          BackButtonListener(
            onBackButtonPressed: _onBack,
            child: _Report(key: ValueKey((due.bookingId, due.checkOut)), due: due, onDone: _done),
          ),
      ],
    );
  }
}

class _Report extends StatelessWidget {
  const _Report({super.key, required this.due, required this.onDone});

  final DueVisit due;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlockSemantics(
      child: BcubeBackground(
        child: Scaffold(
          body: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(BcubeSpacing.md, BcubeSpacing.lg, BcubeSpacing.md, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        due.checkOut ? l10n.visitCheckOutTitle : l10n.visitCheckInTitle,
                        style: BcubeTextStyles.title,
                      ),
                      Text(due.studioName, style: BcubeTextStyles.body.copyWith(color: BcubeColors.accent)),
                    ],
                  ),
                ),
                Expanded(
                  child: ConditionReportBody(bookingId: due.bookingId, checkOut: due.checkOut, onDone: onDone),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
