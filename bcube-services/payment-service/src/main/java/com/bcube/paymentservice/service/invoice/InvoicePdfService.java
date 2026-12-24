package com.bcube.paymentservice.service.invoice;

import com.bcube.paymentservice.persistance.entity.PaymentRefund;

import com.bcube.paymentservice.client.UserDto;
import com.bcube.paymentservice.persistance.entity.Payment;
import com.lowagie.text.Chunk;
import com.lowagie.text.Document;
import com.lowagie.text.DocumentException;
import com.lowagie.text.Element;
import com.lowagie.text.Font;
import com.lowagie.text.FontFactory;
import com.lowagie.text.PageSize;
import com.lowagie.text.Paragraph;
import com.lowagie.text.Phrase;
import com.lowagie.text.Rectangle;
import com.lowagie.text.pdf.PdfPCell;
import com.lowagie.text.pdf.PdfPTable;
import com.lowagie.text.pdf.PdfWriter;
import org.springframework.stereotype.Service;

import java.awt.Color;
import java.io.ByteArrayOutputStream;
import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.ZoneId;
import java.time.format.DateTimeFormatter;
import java.util.Locale;

/**
 * Renders a Payment as an Austrian-compliant invoice PDF (§ 11 UStG): seller name/address/UID,
 * buyer name, sequential invoice number, issue + service date, description/quantity, net amount,
 * VAT rate/amount and gross total are all present. See InvoiceSeller for the
 * seller identity.
 */
@Service
public class InvoicePdfService {

    /** The company as configured now: for new invoices, and old ones issued before the snapshot. */
    private final InvoiceSeller configured;

    public InvoicePdfService(InvoiceSeller configured) {
        this.configured = configured;
        configured.warnIfIncomplete();
    }

    private static final DateTimeFormatter DATE_FMT = DateTimeFormatter.ofPattern("dd.MM.yyyy");
    private static final Color BRAND_ORANGE = new Color(0xff, 0xa7, 0x22);

    private final Font titleFont = FontFactory.getFont(FontFactory.HELVETICA_BOLD, 22, new Color(0x11, 0x11, 0x11));
    private final Font headFont = FontFactory.getFont(FontFactory.HELVETICA_BOLD, 11);
    private final Font boldFont = FontFactory.getFont(FontFactory.HELVETICA_BOLD, 10);
    private final Font normalFont = FontFactory.getFont(FontFactory.HELVETICA, 10);
    private final Font smallFont = FontFactory.getFont(FontFactory.HELVETICA, 8, Color.GRAY);
    private final Font tableHeaderFont = FontFactory.getFont(FontFactory.HELVETICA_BOLD, 9, Color.BLACK);

    public byte[] generate(Payment payment, UserDto buyer) {
        InvoiceSeller seller = sellerOf(payment);
        Document document = new Document(PageSize.A4, 50, 50, 50, 50);
        ByteArrayOutputStream out = new ByteArrayOutputStream();

        try {
            PdfWriter.getInstance(document, out);
            document.open();

            document.add(header(seller));
            document.add(Chunk.NEWLINE);
            document.add(recipientBlock(buyer));
            document.add(Chunk.NEWLINE);
            document.add(Chunk.NEWLINE);

            Paragraph title = new Paragraph("RECHNUNG", titleFont);
            title.setSpacingAfter(12);
            document.add(title);

            document.add(metaTable(payment, buyer));
            document.add(Chunk.NEWLINE);

            Amounts amounts = Amounts.from(payment, seller.vatRate());
            document.add(itemsTable(payment, amounts, seller));
            document.add(Chunk.NEWLINE);

            document.add(summaryTable(amounts, seller));
            document.add(Chunk.NEWLINE);
            document.add(Chunk.NEWLINE);

            document.add(footerBlock(payment, seller));
            document.close();
        } catch (DocumentException e) {
            throw new RuntimeException("Rechnung konnte nicht erstellt werden", e);
        }

        return out.toByteArray();
    }

    /**
     * Credit note for a refund: corrects the invoice by the refunded (gross) amount, with net and
     * VAT shown negative and a reference to the original invoice number.
     */
    public byte[] generateCreditNote(Payment payment, PaymentRefund refund, UserDto buyer) {
        InvoiceSeller seller = sellerOf(payment); // a credit note corrects that invoice: same company, same VAT
        Document document = new Document(PageSize.A4, 50, 50, 50, 50);
        ByteArrayOutputStream out = new ByteArrayOutputStream();

        try {
            PdfWriter.getInstance(document, out);
            document.open();

            document.add(header(seller));
            document.add(Chunk.NEWLINE);
            document.add(recipientBlock(buyer));
            document.add(Chunk.NEWLINE);
            document.add(Chunk.NEWLINE);

            Paragraph title = new Paragraph("GUTSCHRIFT (RECHNUNGSKORREKTUR)", titleFont);
            title.setSpacingAfter(12);
            document.add(title);

            PdfPTable meta = new PdfPTable(2);
            meta.setWidthPercentage(60);
            meta.setHorizontalAlignment(Element.ALIGN_LEFT);
            addMetaRow(meta, "Gutschriftnummer", refund.getCreditNoteNumber());
            addMetaRow(meta, "Datum", DATE_FMT.format(refund.getIssuedAt().atZone(ZoneId.of("Europe/Vienna"))));
            addMetaRow(meta, "Zur Rechnung", payment.getInvoiceNumber());
            if (payment.getBookingDate() != null) {
                addMetaRow(meta, "Leistungsdatum", DATE_FMT.format(payment.getBookingDate()));
            }
            addMetaRow(meta, "Kundennummer", String.valueOf(buyer.getId()));
            document.add(meta);
            document.add(Chunk.NEWLINE);

            BigDecimal gross = Amounts.centsToEuros(refund.getAmountCents());
            BigDecimal net = Amounts.toNet(gross, seller.vatRate());
            BigDecimal vat = gross.subtract(net);

            PdfPTable items = new PdfPTable(new float[]{5.2f, 1.6f});
            items.setWidthPercentage(100);
            items.addCell(headerCell("Beschreibung"));
            items.addCell(headerCell(seller.smallBusiness() ? "Betrag" : "Betrag netto"));
            items.addCell(cell("Erstattung nach Stornierung: Cube-Buchung "
                    + (payment.getStudioName() != null ? payment.getStudioName() : "Cube"), normalFont));
            items.addCell(cell("-" + formatEuro(net), normalFont));
            document.add(items);
            document.add(Chunk.NEWLINE);

            PdfPTable summary = new PdfPTable(2);
            summary.setWidthPercentage(45);
            summary.setHorizontalAlignment(Element.ALIGN_RIGHT);
            if (!seller.smallBusiness()) {
                addSummaryRow(summary, "Nettobetrag", "-" + formatEuro(net), normalFont);
                addSummaryRow(summary, seller.vatPercent() + "% USt", "-" + formatEuro(vat), normalFont);
            }
            addSummaryRow(summary, "Gutschriftbetrag", "-" + formatEuro(gross), boldFont);
            document.add(summary);
            document.add(Chunk.NEWLINE);
            document.add(Chunk.NEWLINE);

            Paragraph footer = new Paragraph();
            footer.add(new Chunk("Der Betrag wird auf die bei der Zahlung verwendete Karte erstattet.\n", smallFont));
            footer.add(new Chunk("Diese Gutschrift wurde elektronisch erstellt und ist auch ohne Unterschrift gültig.\n", smallFont));
            footer.add(new Chunk(seller.contactLine(), smallFont));
            document.add(footer);
            document.close();
        } catch (DocumentException e) {
            throw new RuntimeException("Gutschrift konnte nicht erstellt werden", e);
        }

        return out.toByteArray();
    }

    /**
     * The company and VAT rate as of the invoice's issue (saved with its number): an issued invoice
     * never changes, whatever INVOICE_* says later (§ 11 UStG).
     */
    InvoiceSeller sellerOf(Payment payment) {
        InvoiceSeller issued = InvoiceSeller.fromSnapshot(payment.getInvoiceSeller());
        return issued != null ? issued : configured;
    }

    /** What to save with a new invoice number. */
    public String sellerSnapshot() {
        return configured.snapshot();
    }

    /** The bcube logo (dark, for paper), or null if it can't be read: the invoice is valid without it. */
    private static byte[] logoPng() {
        try (var in = InvoicePdfService.class.getResourceAsStream("/invoice/bcube-logo-dark.png")) {
            return in == null ? null : in.readAllBytes();
        } catch (java.io.IOException e) {
            return null;
        }
    }

    private static final byte[] LOGO = logoPng();

    /** Seller on the left, the logo on the right. */
    private PdfPTable header(InvoiceSeller seller) {
        PdfPTable table = new PdfPTable(new float[]{3, 2});
        table.setWidthPercentage(100);
        PdfPCell left = new PdfPCell(sellerBlock(seller));
        left.setBorder(PdfPCell.NO_BORDER);
        left.setPadding(0);
        table.addCell(left);
        PdfPCell right = new PdfPCell();
        right.setBorder(PdfPCell.NO_BORDER);
        right.setPadding(0);
        right.setHorizontalAlignment(com.lowagie.text.Element.ALIGN_RIGHT);
        if (LOGO != null) {
            try {
                com.lowagie.text.Image logo = com.lowagie.text.Image.getInstance(LOGO);
                logo.scaleToFit(120, 52);
                logo.setAlignment(com.lowagie.text.Image.ALIGN_RIGHT);
                right.addElement(logo);
            } catch (Exception e) {
                // Without the logo the invoice is still complete.
            }
        }
        table.addCell(right);
        return table;
    }

    private Paragraph sellerBlock(InvoiceSeller seller) {
        Paragraph p = new Paragraph();
        p.add(new Chunk(seller.name() + "\n", headFont));
        p.add(new Chunk(String.join("\n", seller.addressLines()), smallFont));
        return p;
    }

    /** Name, address (if known), email. */
    private Paragraph recipientBlock(UserDto buyer) {
        Paragraph p = new Paragraph();
        String name = ((buyer.getFirstName() != null ? buyer.getFirstName() : "") + " "
                + (buyer.getLastName() != null ? buyer.getLastName() : "")).trim();
        p.add(new Chunk(name.isEmpty() ? "Kunde #" + buyer.getId() : name, normalFont));
        p.add(Chunk.NEWLINE);
        if (buyer.hasAddress()) {
            p.add(new Chunk(buyer.getStreet(), normalFont));
            p.add(Chunk.NEWLINE);
            p.add(new Chunk(buyer.getPlz() + " " + buyer.getCity() + ", " + buyer.getCountry(), normalFont));
            p.add(Chunk.NEWLINE);
        }
        if (buyer.getEmail() != null) {
            p.add(new Chunk(buyer.getEmail(), normalFont));
        }
        return p;
    }

    private PdfPTable metaTable(Payment payment, UserDto buyer) {
        PdfPTable table = new PdfPTable(2);
        table.setWidthPercentage(60);
        table.setHorizontalAlignment(Element.ALIGN_LEFT);

        String issueDate = DATE_FMT.format(payment.getInvoiceIssuedAt().atZone(ZoneId.of("Europe/Vienna")));
        addMetaRow(table, "Rechnungsnummer", payment.getInvoiceNumber());
        addMetaRow(table, "Rechnungsdatum", issueDate);
        if (payment.getBookingDate() != null) {
            addMetaRow(table, "Leistungsdatum", DATE_FMT.format(payment.getBookingDate()));
        }
        addMetaRow(table, "Kundennummer", String.valueOf(buyer.getId()));
        return table;
    }

    private void addMetaRow(PdfPTable table, String label, String value) {
        table.addCell(borderlessCell(label, boldFont, 2));
        table.addCell(borderlessCell(value, normalFont, 2));
    }

    private PdfPTable itemsTable(Payment payment, Amounts amounts, InvoiceSeller seller) {
        PdfPTable table = new PdfPTable(new float[]{4f, 1.2f, 1.6f, 1.6f});
        table.setWidthPercentage(100);

        table.addCell(headerCell("Beschreibung"));
        table.addCell(headerCell("Menge"));
        // Small business: no VAT at all, so no "netto" either.
        table.addCell(headerCell(seller.smallBusiness() ? "Einzelpreis" : "Einzelpreis netto"));
        table.addCell(headerCell(seller.smallBusiness() ? "Gesamt" : "Gesamt netto"));

        String description = "Cube-Buchung: " + (payment.getStudioName() != null ? payment.getStudioName() : "Cube");
        String qty = payment.getDurationHours().stripTrailingZeros().toPlainString() + " Std.";
        BigDecimal unitNet = payment.getDurationHours().compareTo(BigDecimal.ZERO) > 0
                ? amounts.netBase().divide(payment.getDurationHours(), 2, RoundingMode.HALF_UP)
                : amounts.netBase();

        table.addCell(cell(description, normalFont));
        table.addCell(cell(qty, normalFont));
        table.addCell(cell(formatEuro(unitNet), normalFont));
        table.addCell(cell(formatEuro(amounts.netBase()), normalFont));

        if (amounts.netDiscount().compareTo(BigDecimal.ZERO) > 0) {
            table.addCell(cell("Gutschein-Rabatt", normalFont));
            table.addCell(cell("", normalFont));
            table.addCell(cell("", normalFont));
            table.addCell(cell("-" + formatEuro(amounts.netDiscount()), normalFont));
        }

        return table;
    }

    private PdfPTable summaryTable(Amounts amounts, InvoiceSeller seller) {
        PdfPTable table = new PdfPTable(2);
        table.setWidthPercentage(45);
        table.setHorizontalAlignment(Element.ALIGN_RIGHT);

        if (!seller.smallBusiness()) {
            addSummaryRow(table, "Nettobetrag", formatEuro(amounts.netTotal()), normalFont);
            addSummaryRow(table, "zzgl. " + seller.vatPercent() + "% USt", formatEuro(amounts.vatTotal()), normalFont);
        }
        addSummaryRow(table, "Gesamtbetrag", formatEuro(amounts.grossTotal()), boldFont);
        return table;
    }

    private void addSummaryRow(PdfPTable table, String label, String value, Font font) {
        PdfPCell l = borderlessCell(label, font, 1);
        l.setHorizontalAlignment(Element.ALIGN_LEFT);
        table.addCell(l);
        PdfPCell v = borderlessCell(value, font, 1);
        v.setHorizontalAlignment(Element.ALIGN_RIGHT);
        table.addCell(v);
    }

    /** As Stripe reported it (e.g. "Apple Pay (Visa •••• 4242)"); a voucher covering everything: "Gutschein". */
    static String paymentMethodText(Payment payment) {
        if (payment.getStatus() == com.bcube.paymentservice.persistance.entity.PaymentStatus.FREE) {
            return "Gutschein";
        }
        String label = payment.getPaymentMethodLabel();
        return label == null || label.isBlank() ? "Online-Zahlung (Stripe)" : label + " (über Stripe)";
    }

    private Paragraph footerBlock(Payment payment, InvoiceSeller seller) {
        Paragraph p = new Paragraph();
        if (seller.smallBusiness()) {
            p.add(new Chunk("Umsatzsteuerfrei aufgrund der Kleinunternehmerregelung (§ 6 Abs. 1 Z 27 UStG).\n", smallFont));
        }
        p.add(new Chunk("Zahlungsart: " + paymentMethodText(payment) + ". Der Betrag wurde bereits beglichen.\n", smallFont));
        p.add(new Chunk("Diese Rechnung wurde elektronisch erstellt und ist auch ohne Unterschrift gültig.\n", smallFont));
        p.add(new Chunk(seller.contactLine(), smallFont));
        return p;
    }

    private PdfPCell headerCell(String text) {
        PdfPCell cell = new PdfPCell(new Phrase(text, tableHeaderFont));
        cell.setBackgroundColor(BRAND_ORANGE);
        cell.setPadding(6);
        return cell;
    }

    private PdfPCell cell(String text, Font font) {
        PdfPCell cell = new PdfPCell(new Phrase(text, font));
        cell.setPadding(6);
        return cell;
    }

    private PdfPCell borderlessCell(String text, Font font, int paddingBottom) {
        PdfPCell cell = new PdfPCell(new Phrase(text, font));
        cell.setBorder(Rectangle.NO_BORDER);
        cell.setPaddingBottom(paddingBottom);
        return cell;
    }

    private String formatEuro(BigDecimal amount) {
        return String.format(Locale.GERMANY, "€ %,.2f", amount);
    }

    /** Gross amounts are the source of truth (Stripe charges gross); net/VAT are derived from them
     *  independently per figure, so summary net + VAT always reconciles exactly to the gross total. */
    private record Amounts(BigDecimal netBase, BigDecimal netDiscount, BigDecimal netTotal,
                            BigDecimal vatTotal, BigDecimal grossTotal) {
        static Amounts from(Payment payment, BigDecimal vatRate) {
            BigDecimal grossBase = centsToEuros(payment.getBaseAmountCents());
            BigDecimal grossDiscount = centsToEuros(payment.getDiscountAmountCents());
            BigDecimal grossTotal = centsToEuros(payment.getFinalAmountCents());

            BigDecimal netBase = toNet(grossBase, vatRate);
            BigDecimal netDiscount = toNet(grossDiscount, vatRate);
            BigDecimal netTotal = toNet(grossTotal, vatRate);
            BigDecimal vatTotal = grossTotal.subtract(netTotal);

            return new Amounts(netBase, netDiscount, netTotal, vatTotal, grossTotal);
        }

        private static BigDecimal centsToEuros(Integer cents) {
            return BigDecimal.valueOf(cents == null ? 0 : cents).divide(BigDecimal.valueOf(100), 2, RoundingMode.HALF_UP);
        }

        private static BigDecimal toNet(BigDecimal gross, BigDecimal vatRate) {
            return gross.divide(BigDecimal.ONE.add(vatRate), 2, RoundingMode.HALF_UP);
        }
    }
}
