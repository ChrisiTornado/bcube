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
}
