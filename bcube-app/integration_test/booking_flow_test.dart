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
    await tap(tester, button('Jetzt buchen'));

    final outcome = await waitForAny(tester, [
      find.textContaining('erfolgreich gebucht'),
      find.text('Zahlung erforderlich'),
    ]);
    if (outcome == 0) {
      debugPrint('booking: confirmed (nothing to pay)');
      return;
    }
    // A paid cube: the booking is PENDING. Discarding cancels it so the slot is free again.
    debugPrint('booking: payment due, discarding');
    await tap(tester, button('Buchung verwerfen'));
    await waitFor(tester, find.text('Die Buchung wurde verworfen.'));
    expect(find.text('Jetzt buchen'), findsOneWidget);
  });
}
