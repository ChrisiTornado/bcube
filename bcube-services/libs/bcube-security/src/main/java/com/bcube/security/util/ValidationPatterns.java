package com.bcube.security.util;

/**
 * Every input rule of the backend: the regular expressions and what to say when one does not match.
 * Deliberately lenient: they catch typos and obviously wrong input, not every exotic case. The web
 * has the same rules in shared/util/validation-patterns.ts.
 *
 * <p>Text is never rewritten ("escaped") on the way in: queries are parameterised and HTML is escaped
 * where it is written out, so names like "O'Brien" and addresses like "Gasse 1/2/3" stay as typed.
 *
 * <p>All field rules let an empty value pass; whether a field is required is {@code @NotBlank}'s job.
 */
public final class ValidationPatterns {

    /** Something, an @, something. */
    public static final String EMAIL = "\\s*|\\s*[^\\s@<>]+@[^\\s@<>]+\\s*";
    public static final String EMAIL_MESSAGE = "Bitte gib eine gültige E-Mail-Adresse ein";

    /** Digits, optionally grouped with spaces, / or - and starting with +. */
    public static final String PHONE = "\\s*|\\s*\\+?[0-9](?:[ /-]*[0-9]){3,19}\\s*";
    public static final String PHONE_MESSAGE = "Bitte gib eine gültige Telefonnummer ein";

    /** Postcode: digits only. */
    public static final String PLZ = "\\s*|\\s*[0-9]{3,10}\\s*";
    public static final String PLZ_MESSAGE = "PLZ: nur Ziffern";

    /** A person's, town's or country's name: at least one letter, no markup or control characters. */
    public static final String NAME = "\\s*|(?=.*\\p{L})[^<>\\p{Cc}]+";
    public static final String NAME_MESSAGE = "Bitte verwende einen Namen ohne die Zeichen < und >";

    /** One line of free text (street, cube or voucher name): no markup or control characters. */
    public static final String LINE = "[^<>\\p{Cc}]*";
    public static final String LINE_MESSAGE = "Die Zeichen < und > sind nicht erlaubt";

    /** Letters, digits, - and _ in one word. */
    public static final String VOUCHER_CODE = "\\s*|[\\p{L}\\p{N}_-]{2,40}";
    public static final String VOUCHER_CODE_MESSAGE = "Gutscheincode: nur Buchstaben, Ziffern, - und _";

    public static final String SIX_DIGITS = "\\d{6}";
    public static final String SIX_DIGITS_MESSAGE = "Der Code hat 6 Ziffern";

    public static final String LANGUAGE = "de|en";
    public static final String LIGHT_MODE = "white|color|scene";
    public static final String LIGHT_SCENE = "sunset|ocean|forest|campfire";

    public static final String INVOICE_NUMBER = "[A-Za-z0-9-]*";

    /** A request id taken over from the caller: safe to write into logs and headers. */
    public static final String REQUEST_ID = "[A-Za-z0-9._-]{1,64}";

    private ValidationPatterns() {
    }
}
