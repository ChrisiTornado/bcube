package com.bcube.userservice.i18n;

import java.util.Map;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

/**
 * The other services hand over dates, times and amounts already written in German
 * ("05. August 2026", "12:00–15:00 Uhr", "€ 1.234,50"); for an English email they are rewritten
 * here ("05 August 2026", "12:00–15:00", "€1,234.50").
 */
public final class EmailText {

    private static final Map<String, String> MONTHS = Map.ofEntries(
            Map.entry("Jänner", "January"), Map.entry("Januar", "January"), Map.entry("Februar", "February"),
            Map.entry("Feber", "February"), Map.entry("März", "March"), Map.entry("April", "April"),
            Map.entry("Mai", "May"), Map.entry("Juni", "June"), Map.entry("Juli", "July"),
            Map.entry("August", "August"), Map.entry("September", "September"), Map.entry("Oktober", "October"),
            Map.entry("November", "November"), Map.entry("Dezember", "December"));
    private static final Pattern MONTH = Pattern.compile("\\b(" + String.join("|", MONTHS.keySet()) + ")\\b");
    private static final Pattern DAY_DOT = Pattern.compile("\\b(\\d{1,2})\\. (?=[A-Z])");
    private static final Pattern EURO = Pattern.compile("€\\s?(\\d{1,3}(?:\\.\\d{3})*),(\\d{2})");

    private EmailText() {
    }

    public static String date(String german) {
        if (german == null) return null;
        Matcher month = MONTH.matcher(german);
        String withMonth = month.replaceAll(m -> MONTHS.get(m.group(1)));
        return DAY_DOT.matcher(withMonth).replaceAll("$1 ").replace(",", "");
    }

    public static String time(String german) {
        return german == null ? null : german.replace(" Uhr", "").trim();
    }

    public static String amount(String german) {
        if (german == null) return null;
        Matcher euro = EURO.matcher(german);
        return euro.replaceAll(m -> Matcher.quoteReplacement("€" + m.group(1).replace('.', ',') + "." + m.group(2)));
    }

    private static final Pattern HIDDEN = Pattern.compile("(?is)<head.*?</head>|<div style=\"display:none[^>]*>.*?</div>");
    private static final Pattern LINK = Pattern.compile("(?is)<a [^>]*href=\"([^\"]+)\"[^>]*>(.*?)</a>");
    private static final Pattern BREAK = Pattern.compile("(?i)</(p|h1|h2|tr|table|div)>|<br\\s*/?>");
    private static final Pattern CELL = Pattern.compile("(?i)</td>");
    private static final Pattern TAG = Pattern.compile("<[^>]+>");

    /**
     * The plain-text version of an HTML mail: the visible text, table cells side by side, links as
     * "label: url" (the logo link becomes just the url, so it is dropped). Good enough for spam
     * filters and text-only clients; the HTML part is what people see.
     */
    public static String plain(String html) {
        String text = HIDDEN.matcher(html).replaceAll("");
        text = LINK.matcher(text).replaceAll(match -> {
            String label = TAG.matcher(match.group(2)).replaceAll("").strip();
            return java.util.regex.Matcher.quoteReplacement(label.isEmpty() ? "" : label + ": " + match.group(1));
        });
        text = BREAK.matcher(text).replaceAll("\n");
        text = CELL.matcher(text).replaceAll("  ");
        text = TAG.matcher(text).replaceAll("");
        text = text.replace("&nbsp;", " ").replace("&amp;", "&").replace("&lt;", "<").replace("&gt;", ">")
                .replace("&quot;", "\"").replace("&#39;", "'");
        StringBuilder out = new StringBuilder();
        for (String line : text.split("\n")) {
            String trimmed = line.replaceAll("\\s+", " ").strip();
            if (trimmed.isEmpty()) {
                if (!out.isEmpty() && !out.toString().endsWith("\n\n")) out.append('\n');
            } else {
                out.append(trimmed).append('\n');
            }
        }
        return out.toString().strip() + "\n";
    }
}
