package com.bcube.paymentservice.service.invoice;

import com.bcube.paymentservice.persistance.entity.Payment;
import com.bcube.paymentservice.persistance.entity.PaymentStatus;
import com.bcube.paymentservice.client.UserDto;
import com.lowagie.text.pdf.PdfReader;
import com.lowagie.text.pdf.parser.PdfTextExtractor;
import org.junit.jupiter.api.Test;

import java.math.BigDecimal;
import java.time.Instant;
import java.time.LocalDate;

import static org.assertj.core.api.Assertions.assertThat;

class InvoicePdfServiceTest {

    private static Payment payment(PaymentStatus status, String method) {
        Payment payment = new Payment();
        payment.setId(10L);
        payment.setBookingId(77L);
        payment.setUserId(2L);
        payment.setStudioId(1L);
        payment.setStudioName("Cube Neubau");
        payment.setBookingDate(LocalDate.of(2027, 3, 5));
        payment.setHourlyRateCentsSnapshot(2000);
        payment.setDurationHours(new BigDecimal("2"));
        payment.setBaseAmountCents(4000);
        payment.setDiscountAmountCents(0);
        payment.setFinalAmountCents(4000);
        payment.setCurrency("eur");
        payment.setStatus(status);
        payment.setInvoiceNumber("BC-2027-0001");
        payment.setInvoiceIssuedAt(Instant.parse("2027-03-01T10:00:00Z"));
        payment.setPaymentMethodLabel(method);
        return payment;
    }

    private static String text(byte[] pdf) throws Exception {
        try (PdfReader reader = new PdfReader(pdf)) {
            StringBuilder text = new StringBuilder();
            PdfTextExtractor extractor = new PdfTextExtractor(reader);
            for (int page = 1; page <= reader.getNumberOfPages(); page++) {
                text.append(extractor.getTextFromPage(page)).append('\n');
            }
            return text.toString();
        }
    }

    private static final UserDto BUYER = new UserDto(2L, "anna@example.com", null, "Anna", "Muster", "Gasse 1", "1100", "Wien", "Österreich");

    @Test
    void showsTheConfiguredCompanyVatAndHowItWasPaid() throws Exception {
        String text = text(new InvoicePdfService(InvoiceSeller.example()).generate(payment(PaymentStatus.SUCCEEDED, "Apple Pay (Visa •••• 4242)"), BUYER));

        assertThat(text).contains("BCUBE GmbH", "Musterstraße 1", "UID-Nummer: ATU00000000", "FN 000000a",
                "20% USt", "Apple Pay (Visa •••• 4242) (über Stripe)", "Anna Muster");
        assertThat(text).doesNotContain("Kreditkarte", "CUBE Bookings");
    }

    @Test
    void carriesTheLogoAndWritesÖsterreichCorrectly() throws Exception {
        byte[] pdf = new InvoicePdfService(InvoiceSeller.example()).generate(payment(PaymentStatus.SUCCEEDED, null), BUYER);
        assertThat(text(pdf)).contains("Österreich").doesNotContain("Ã");
        try (PdfReader reader = new PdfReader(pdf)) {
            var resources = reader.getPageN(1).getAsDict(com.lowagie.text.pdf.PdfName.RESOURCES);
            assertThat(resources.getAsDict(com.lowagie.text.pdf.PdfName.XOBJECT)).as("the logo image").isNotNull();
        }
    }

    @Test
    void smallBusinessInvoicesHaveNoVatButTheRequiredNote() throws Exception {
        InvoiceSeller seller = new InvoiceSeller("BCUBE GmbH", "Gasse 2", "1010 Wien", "Österreich", "", "", "office@bcube.at", "", 0);

        String text = text(new InvoicePdfService(seller).generate(payment(PaymentStatus.SUCCEEDED, null), BUYER));

        assertThat(text).contains("Kleinunternehmerregelung", "Online-Zahlung (Stripe)", "40,00");
        assertThat(text).doesNotContain("USt\n", "% USt", "UID-Nummer");
    }

    @Test
    void aVoucherCoveringEverythingSaysSo() throws Exception {
        String text = text(new InvoicePdfService(InvoiceSeller.example()).generate(payment(PaymentStatus.FREE, null), BUYER));
        assertThat(text).contains("Zahlungsart: Gutschein");
    }

    @Test
    void anIssuedInvoiceKeepsItsCompanyAndVatWhenTheSettingsChange() throws Exception {
        Payment issued = payment(PaymentStatus.SUCCEEDED, null);
        issued.setInvoiceSeller(new InvoicePdfService(InvoiceSeller.example()).sellerSnapshot()); // issued at 20 %

        InvoiceSeller now = new InvoiceSeller("BCUBE GmbH", "Neue Gasse 5", "1020 Wien", "Österreich", "", "", "office@bcube.at", "", 0);
        String text = text(new InvoicePdfService(now).generate(issued, BUYER));

        assertThat(text).contains("Musterstraße 1", "20% USt", "Einzelpreis netto").doesNotContain("Neue Gasse 5", "Kleinunternehmerregelung");
    }

    @Test
    void smallBusinessColumnsSayNothingAboutNetto() throws Exception {
        InvoiceSeller seller = new InvoiceSeller("BCUBE GmbH", "Gasse 2", "1010 Wien", "Österreich", "", "", "office@bcube.at", "", 0);
        assertThat(text(new InvoicePdfService(seller).generate(payment(PaymentStatus.SUCCEEDED, null), BUYER))).doesNotContain("netto");
    }
}
