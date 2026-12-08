package com.bcube.paymentservice;

import org.junit.jupiter.api.Test;
import org.springframework.boot.env.PropertiesPropertySourceLoader;
import org.springframework.core.io.ClassPathResource;

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;

import static org.assertj.core.api.Assertions.assertThat;

/** The invoice once read "Ã–sterreich": Spring reads .properties as ISO-8859-1. */
class PropertiesEncodingTest {

    @Test
    void propertiesHoldNoRawUmlauts() throws IOException {
        String text = Files.readString(Path.of("src/main/resources/application.properties"), StandardCharsets.UTF_8);
        assertThat(text.lines().filter(line -> !line.startsWith("#")).filter(line -> line.chars().anyMatch(c -> c > 127)))
                .as("non-ASCII characters outside comments; write them as \\uXXXX")
                .isEmpty();
    }

    @Test
    void theInvoiceCountryDefaultsToÖsterreich() throws IOException {
        var source = new PropertiesPropertySourceLoader().load("app", new ClassPathResource("application.properties")).getFirst();
        assertThat(String.valueOf(source.getProperty("bcube.invoice.country"))).isEqualTo("${INVOICE_COUNTRY:Österreich}");
    }
}
