package com.bcube.userservice.security;

import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpSession;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

/**
 * Where the Google sign-in sends the browser back to: the web app, or the mobile app when the
 * mobile app started the flow ({@code /oauth2/authorization/google?client=app}).
 *
 * <p>The request only chooses between two targets that are both fixed by configuration
 * ({@code frontend.url} and {@code oauth.app-redirect-uri}), so this is not an open redirect.
 * The choice is kept in the session the OAuth2 login chain already uses for state/PKCE (see
 * {@link OAuth2LoginSecurityConfig}) and is removed once the flow ends.
 */
@Component
public class OAuth2ClientRedirects {
    static final String CLIENT_PARAM = "client";
    static final String APP_CLIENT = "app";
    static final String SESSION_ATTRIBUTE = OAuth2ClientRedirects.class.getName() + ".client";

    private final String frontendUrl;
    private final String appRedirectUri;

    public OAuth2ClientRedirects(
            @Value("${frontend.url}") String frontendUrl,
            @Value("${oauth.app-redirect-uri:at.bcube.app://oauth-callback}") String appRedirectUri) {
        this.frontendUrl = frontendUrl;
        this.appRedirectUri = appRedirectUri;
    }

    /** At the start of the flow: remember which client started it (a new start overwrites an old one). */
    public void rememberClient(HttpServletRequest request) {
        HttpSession session = request.getSession(true);
        if (APP_CLIENT.equals(request.getParameter(CLIENT_PARAM))) {
            session.setAttribute(SESSION_ATTRIBUTE, APP_CLIENT);
        } else {
            session.removeAttribute(SESSION_ATTRIBUTE);
        }
    }

    /** Whether the app started the flow (without ending it). */
    public boolean startedByApp(HttpServletRequest request) {
        HttpSession session = request.getSession(false);
        return session != null && APP_CLIENT.equals(session.getAttribute(SESSION_ATTRIBUTE));
    }

    /** Base URL for a successful sign-in; the caller appends the result as fragment. Ends the flow. */
    public String successUrl(HttpServletRequest request) {
        return consumeIsApp(request) ? appRedirectUri : frontendUrl + "/auth/oauth-callback";
    }

    /** Full URL for a failed sign-in, with {@code #error=<code>}. Ends the flow. */
    public String errorUrl(HttpServletRequest request, String errorCode) {
        String base = consumeIsApp(request) ? appRedirectUri : frontendUrl + "/login";
        return base + "#error=" + errorCode;
    }

    private boolean consumeIsApp(HttpServletRequest request) {
        HttpSession session = request.getSession(false);
        if (session == null) {
            return false;
        }
        boolean app = APP_CLIENT.equals(session.getAttribute(SESSION_ATTRIBUTE));
        session.removeAttribute(SESSION_ATTRIBUTE);
        return app;
    }
}
