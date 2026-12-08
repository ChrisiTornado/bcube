package com.bcube.userservice.exception;

/** Right password, but the address of this e-mail account is not confirmed yet: no session. */
public class EmailNotVerifiedException extends RuntimeException {
    private final String email;

    public EmailNotVerifiedException(String email) {
        super("Bitte bestätige zuerst deine E-Mail-Adresse. Wir haben dir einen Code geschickt.");
        this.email = email;
    }

    public String getEmail() {
        return email;
    }
}
