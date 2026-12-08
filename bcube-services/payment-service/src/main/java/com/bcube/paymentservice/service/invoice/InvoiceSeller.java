package com.bcube.paymentservice.service.invoice;

import lombok.extern.slf4j.Slf4j;
import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.boot.context.properties.bind.DefaultValue;

import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.List;

/**
 * The company on every invoice and credit note (bcube.invoice.*, env INVOICE_*), and the VAT rate.
 * Must match the Impressum. An invoice must show name, address and UID (§ 11 UStG); what is missing
 * is logged at startup rather than filled with made-up values.
 *
 * @param vatPercent 20 (Austrian standard rate); 0 for the small-business exemption, which then
 *                   prints the required note instead of a VAT line
 */
@Slf4j
@ConfigurationProperties(prefix = "bcube.invoice")
public record InvoiceSeller(
        @DefaultValue("BCUBE GmbH") String name,
        @DefaultValue("") String street,
        @DefaultValue("") String zipCity,
        @DefaultValue("Österreich") String country,
        @DefaultValue("") String uid,
        @DefaultValue("") String companyRegister,
        @DefaultValue("office@bcube.at") String email,
        @DefaultValue("") String phone,
        @DefaultValue("20") int vatPercent
) {
    public InvoiceSeller {
        if (vatPercent < 0 || vatPercent > 100) {
            throw new IllegalArgumentException("bcube.invoice.vat-percent must be between 0 and 100");
        }
        name = name == null ? "" : name;
        street = street == null ? "" : street;
        zipCity = zipCity == null ? "" : zipCity;
        country = country == null ? "" : country;
        uid = uid == null ? "" : uid;
        companyRegister = companyRegister == null ? "" : companyRegister;
        email = email == null ? "" : email;
        phone = phone == null ? "" : phone;
    }

    /** Logged once at startup: an invoice without these is not valid (§ 11 UStG). */
    public void warnIfIncomplete() {
        List<String> missing = new ArrayList<>();
        if (street.isBlank()) missing.add("INVOICE_STREET");
        if (zipCity.isBlank()) missing.add("INVOICE_ZIP_CITY");
        if (uid.isBlank() && vatPercent > 0) missing.add("INVOICE_UID");
        if (!missing.isEmpty()) {
            log.warn("Rechnungsangaben unvollständig, bitte setzen: {} (sonst fehlen sie auf jeder Rechnung)", missing);
        }
    }

    private static final tools.jackson.databind.json.JsonMapper JSON = tools.jackson.databind.json.JsonMapper.builder().build();

    /** Saved with each invoice number, so the invoice never changes afterwards. */
    public String snapshot() {
        return JSON.writeValueAsString(this);
    }

    /** The company as saved with an invoice; null for invoices issued before snapshots existed. */
    public static InvoiceSeller fromSnapshot(String snapshot) {
        return snapshot == null || snapshot.isBlank() ? null : JSON.readValue(snapshot, InvoiceSeller.class);
    }

    public boolean smallBusiness() {
        return vatPercent == 0;
    }

    public BigDecimal vatRate() {
        return BigDecimal.valueOf(vatPercent).movePointLeft(2);
    }

    /** One line each for the header block; empty values are left out. */
    public List<String> addressLines() {
        List<String> lines = new ArrayList<>();
        if (!street.isBlank()) lines.add(street);
        String city = String.join(", ", List.of(zipCity, country).stream().filter(value -> !value.isBlank()).toList());
        if (!city.isBlank()) lines.add(city);
        if (!uid.isBlank()) lines.add("UID-Nummer: " + uid);
        if (!companyRegister.isBlank()) lines.add(companyRegister);
        return lines;
    }

    public String contactLine() {
        return String.join(" · ", List.of(name, email, phone).stream().filter(value -> !value.isBlank()).toList());
    }

    /** Test and preview default: the operator, VAT 20 %. */
    public static InvoiceSeller example() {
        return new InvoiceSeller("BCUBE GmbH", "Musterstraße 1", "1010 Wien", "Österreich", "ATU00000000",
                "FN 000000a, Handelsgericht Wien", "office@bcube.at", "+43 1 0000000", 20);
    }
}
