package com.bcube.security.util;

/** Regular expressions for cleaning up text (input rules are in {@link ValidationPatterns}). */
public final class TextPatterns {

    public static final String TRAILING_SLASHES = "/+$";
    public static final String NON_DIGITS = "[^0-9]";
    public static final String WHITESPACE = "\\s";
    public static final String WHITESPACE_RUN = "\\s+";
    /** The BEGIN/END lines around a key in PEM format. */
    public static final String PEM_MARKERS = "-----(BEGIN|END) PRIVATE KEY-----";

    private TextPatterns() {
    }
}
