package com.bcube.security.i18n;

import java.io.BufferedReader;
import java.io.IOException;
import java.io.InputStream;
import java.io.InputStreamReader;
import java.io.UncheckedIOException;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

/**
 * The API speaks German; for English clients its messages are translated here, from the
 * dictionary {@code bcube/messages-en.tsv} (German, tab, English; {@code {}} for a variable part
 * such as an id or a time). A message missing from the dictionary stays German.
 */
public final class Messages {

    public static final String GERMAN = "de";
    public static final String ENGLISH = "en";

    private static final Messages INSTANCE = load("bcube/messages-en.tsv");

    private final Map<String, String> exact;
    private final List<Template> templates;

    private Messages(Map<String, String> exact, List<Template> templates) {
        this.exact = exact;
        this.templates = templates;
    }

    /** "en" for an Accept-Language (or stored preference) that starts with English, otherwise "de". */
    public static String language(String acceptLanguageOrCode) {
        if (acceptLanguageOrCode == null) return GERMAN;
        String first = acceptLanguageOrCode.split(",")[0].trim().toLowerCase(Locale.ROOT);
        return first.startsWith(ENGLISH) ? ENGLISH : GERMAN;
    }

    /** {@code message} in {@code language} ("de" or "en"). */
    public static String translate(String message, String language) {
        return ENGLISH.equals(language) ? INSTANCE.toEnglish(message) : message;
    }

    String toEnglish(String message) {
        if (message == null || message.isBlank()) return message;
        String direct = exact.get(message);
        if (direct != null) return direct;
        for (Template template : templates) {
            Matcher matcher = template.pattern.matcher(message);
            if (matcher.matches()) {
                Object[] parts = new String[matcher.groupCount()];
                for (int i = 0; i < parts.length; i++) {
                    parts[i] = toEnglish(matcher.group(i + 1));
                }
                return template.english.formatted(parts);
            }
        }
        return message;
    }

    static Messages load(String resource) {
        Map<String, String> exact = new HashMap<>();
        List<Template> templates = new ArrayList<>();
        InputStream in = Messages.class.getClassLoader().getResourceAsStream(resource);
        if (in == null) return new Messages(exact, templates);
        try (BufferedReader reader = new BufferedReader(new InputStreamReader(in, StandardCharsets.UTF_8))) {
            String line;
            while ((line = reader.readLine()) != null) {
                if (line.isBlank() || line.startsWith("#")) continue;
                int tab = line.indexOf('\t');
                if (tab < 0) continue;
                String german = line.substring(0, tab);
                String english = line.substring(tab + 1);
                if (german.contains("{}")) {
                    templates.add(Template.of(german, english));
                } else {
                    exact.put(german, english);
                }
            }
        } catch (IOException e) {
            throw new UncheckedIOException(e);
        }
        // The most specific (longest fixed text) first, so "... storniert {}" wins over a shorter one.
        templates.sort(Comparator.comparingInt((Template t) -> t.fixedLength).reversed());
        return new Messages(exact, templates);
    }

    private record Template(Pattern pattern, String english, int fixedLength) {
        static Template of(String german, String english) {
            String[] fixed = german.split("\\{}", -1);
            StringBuilder regex = new StringBuilder();
            int length = 0;
            for (int i = 0; i < fixed.length; i++) {
                if (i > 0) regex.append("(.+?)");
                regex.append(Pattern.quote(fixed[i]));
                length += fixed[i].length();
            }
            return new Template(Pattern.compile(regex.toString(), Pattern.DOTALL),
                    english.replace("%", "%%").replace("{}", "%s"), length);
        }
    }
}
