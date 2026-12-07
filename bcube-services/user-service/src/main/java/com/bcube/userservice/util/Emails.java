package com.bcube.userservice.util;

import java.util.Locale;

/** Email addresses are stored trimmed and in lower case; lookups ignore case. */
public final class Emails {
    private Emails() { }

    public static String normalize(String email) {
        return email == null ? null : email.trim().toLowerCase(Locale.ROOT);
    }
}
