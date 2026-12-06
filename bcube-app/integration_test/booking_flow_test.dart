// Books a cube on a running dev stack through the real app. See integration_test/README.md.
import 'package:app/features/studios/presentation/widgets/studio_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

void main() {
  setUpDeviceTests();

  testWidgets('studio list -> detail -> checkout -> booked (or payment due, then discarded)', (tester) async {
    await launch(tester);
    await ensureSignedOut(tester);
    await registerFreshAccount(tester);

    // The list loads real studios with their thumbnails.
    await waitFor(tester, find.byType(StudioCard));
    await tap(tester, find.byType(StudioCard).first);

    // Detail: the picker preselects a free range once the occupied times are loaded.
    await waitFor(tester, find.text('Über den Cube'));
    await scrollTo(tester, find.text('Termin wählen'));
    await waitFor(tester, find.bySemanticsLabel(RegExp(r'^Von \d\d:\d\d$')));
    await scrollTo(tester, find.text('Weiter'));
    await tap(tester, button('Weiter'));

    await waitFor(tester, find.text('Buchung prüfen'));
    // "Jetzt buchen" when nothing is owed, "Zahlungspflichtig buchen" for a paid cube.
    const labels = ['Jetzt buchen', 'Zahlungspflichtig buchen'];
    final paid = await waitForAny(tester, [for (final label in labels) find.bySemanticsLabel(label)]) == 1;
    if (paid) {
      // Booking now opens Stripe's native sheet, which a Dart test can neither fill nor close: the
      // run stops at the summary. Paying is checked by hand (see README).
      expect(find.text('Gesamt'), findsOneWidget);
      debugPrint('booking: paid cube, stopping before the payment sheet');
      return;
    }
    await tap(tester, button(labels.first));
    await waitFor(tester, find.textContaining('erfolgreich gebucht'));
  });
}
