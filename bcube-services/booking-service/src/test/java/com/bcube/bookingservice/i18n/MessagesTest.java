package com.bcube.bookingservice.i18n;

import com.bcube.security.i18n.Messages;
import org.junit.jupiter.api.Test;

import static org.assertj.core.api.Assertions.assertThat;

/** The shared German -> English dictionary (libs/bcube-security), with the booking messages. */
class MessagesTest {

    @Test
    void picksTheLanguageFromTheHeader() {
        assertThat(Messages.language(null)).isEqualTo("de");
        assertThat(Messages.language("de-AT,de;q=0.9,en;q=0.8")).isEqualTo("de");
        assertThat(Messages.language("en-GB,en;q=0.9")).isEqualTo("en");
        assertThat(Messages.language("fr")).isEqualTo("de");
    }

    @Test
    void germanStaysAsItIs() {
        assertThat(Messages.translate("Diese Buchung ist bereits storniert", "de")).isEqualTo("Diese Buchung ist bereits storniert");
    }

    @Test
    void translatesFixedAndTemplatedMessages() {
        assertThat(Messages.translate("Diese Buchung ist bereits storniert", "en")).isEqualTo("This booking is already cancelled");
        assertThat(Messages.translate("Buchungen sind bis spätestens 30 Minuten vor Beginn möglich", "en"))
                .isEqualTo("Bookings are possible up to 30 minutes before the start");
        assertThat(Messages.translate("Einchecken ist ab 13:45 Uhr möglich", "en")).isEqualTo("Check-in is possible from 13:45");
    }

    @Test
    void translatesMessagesInsideMessages() {
        String german = "Buchung: 12 erfolgreich storniert Achtung: Du hast bereits 2 Stornierungen in dieser Stunde. Bei 1 weiteren wirst du vorübergehend gesperrt.";
        assertThat(Messages.translate(german, "en")).isEqualTo(
                "Booking 12 cancelled. Note: you've already cancelled 2 times this hour. After 1 more you'll be temporarily blocked.");
    }

    @Test
    void unknownMessagesStayGerman() {
        assertThat(Messages.translate("Etwas völlig Neues", "en")).isEqualTo("Etwas völlig Neues");
        assertThat(Messages.translate(null, "en")).isNull();
    }
}
