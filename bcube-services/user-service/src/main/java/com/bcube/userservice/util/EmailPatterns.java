package com.bcube.userservice.util;

import java.util.List;
import java.util.regex.Pattern;

/** The patterns that translate a mail and turn its HTML into the plain-text part. */
public final class EmailPatterns {

    public static final Pattern DAY_DOT = Pattern.compile("\\b(\\d{1,2})\\. (?=[A-Z])");
    public static final Pattern EURO = Pattern.compile("€\\s?(\\d{1,3}(?:\\.\\d{3})*),(\\d{2})");
    public static final Pattern HIDDEN = Pattern.compile("(?is)<head.*?</head>|<div style=\"display:none[^>]*>.*?</div>");
    public static final Pattern LINK = Pattern.compile("(?is)<a [^>]*href=\"([^\"]+)\"[^>]*>(.*?)</a>");
    public static final Pattern BREAK = Pattern.compile("(?i)</(p|h1|h2|tr|table|div)>|<br\\s*/?>");
    public static final Pattern CELL = Pattern.compile("(?i)</td>");
    public static final Pattern TAG = Pattern.compile("<[^>]+>");

    /** Any of these words, standing alone. */
    public static Pattern anyWholeWord(Iterable<String> words) {
        return Pattern.compile("\\b(" + String.join("|", words) + ")\\b");
    }

    private EmailPatterns() {
    }
}
