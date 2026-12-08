package com.bcube.userservice.i18n;

import com.bcube.security.i18n.Messages;
import jakarta.servlet.http.HttpServletRequest;
import org.springframework.http.HttpHeaders;
import org.springframework.web.context.request.RequestContextHolder;
import org.springframework.web.context.request.ServletRequestAttributes;

import java.util.Optional;

/** The language ("de"/"en") of the current request, when it states one (Accept-Language). */
public final class RequestLanguage {

    private RequestLanguage() {
    }

    public static Optional<String> current() {
        if (!(RequestContextHolder.getRequestAttributes() instanceof ServletRequestAttributes attributes)) {
            return Optional.empty();
        }
        HttpServletRequest request = attributes.getRequest();
        String header = request.getHeader(HttpHeaders.ACCEPT_LANGUAGE);
        return header == null || header.isBlank() ? Optional.empty() : Optional.of(Messages.language(header));
    }
}
