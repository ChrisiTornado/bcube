package com.bcube.userservice.security;

import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.springframework.web.filter.OncePerRequestFilter;

import java.io.IOException;

/**
 * Runs before Spring's authorization-request redirect on {@code /oauth2/authorization/**}, so the
 * client choice ({@code ?client=app}) is in the session when Google calls back.
 */
class OAuth2ClientCaptureFilter extends OncePerRequestFilter {
    static final String AUTHORIZATION_PATH_PREFIX = "/oauth2/authorization/";

    private final OAuth2ClientRedirects redirects;

    OAuth2ClientCaptureFilter(OAuth2ClientRedirects redirects) {
        this.redirects = redirects;
    }

    @Override
    protected boolean shouldNotFilter(HttpServletRequest request) {
        return !request.getRequestURI().startsWith(AUTHORIZATION_PATH_PREFIX);
    }

    @Override
    protected void doFilterInternal(HttpServletRequest request, HttpServletResponse response, FilterChain filterChain)
            throws ServletException, IOException {
        redirects.rememberClient(request);
        filterChain.doFilter(request, response);
    }
}
