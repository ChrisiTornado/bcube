package com.bcube.userservice.util;

import com.bcube.security.util.ValidationPatterns;
import org.junit.jupiter.api.Test;

import static org.assertj.core.api.Assertions.assertThat;

class ValidationPatternsTest {

    @Test
    void acceptsUsualInput() {
        assertThat("max@bcube.at").matches(ValidationPatterns.EMAIL);
        assertThat("+43 664 1234567").matches(ValidationPatterns.PHONE);
        assertThat("0664/123-45 67").matches(ValidationPatterns.PHONE);
        assertThat("1010").matches(ValidationPatterns.PLZ);
        assertThat("O'Brien-Müller").matches(ValidationPatterns.NAME);
        // Slashes and SQL-like words are ordinary text: queries are parameterised.
        assertThat("Gasse 1/2/3; DROP TABLE users; --").matches(ValidationPatterns.LINE);
        assertThat("SOMMER-24").matches(ValidationPatterns.VOUCHER_CODE);
    }

    @Test
    void rejectsInputOfTheWrongForm() {
        assertThat("max.bcube.at").doesNotMatch(ValidationPatterns.EMAIL);
        assertThat("abc").doesNotMatch(ValidationPatterns.PHONE);
        assertThat("12+34").doesNotMatch(ValidationPatterns.PHONE);
        assertThat("10a0").doesNotMatch(ValidationPatterns.PLZ);
        assertThat("<script>").doesNotMatch(ValidationPatterns.NAME);
        assertThat("<b>").doesNotMatch(ValidationPatterns.LINE);
        assertThat("two words").doesNotMatch(ValidationPatterns.VOUCHER_CODE);
    }
}
