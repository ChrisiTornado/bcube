package com.bcube.userservice.security;

import jakarta.servlet.FilterChain;
import org.junit.jupiter.api.Test;
import org.springframework.mock.web.MockHttpServletRequest;
import org.springframework.mock.web.MockHttpServletResponse;
import org.springframework.mock.web.MockHttpSession;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.verify;

/** Which client (web or mobile app) the Google sign-in returns to. Plain unit test, no Spring context. */
class OAuth2ClientRedirectsTest {

    private static final String APP = "at.bcube.app://oauth-callback";
    private final OAuth2ClientRedirects redirects = new OAuth2ClientRedirects("https://bcube.at", APP);
    private final MockHttpSession session = new MockHttpSession();

    private MockHttpServletRequest start(String client) {
        MockHttpServletRequest request = new MockHttpServletRequest("GET", "/oauth2/authorization/google");
        request.setSession(session);
        if (client != null) {
            request.setParameter("client", client);
        }
        redirects.rememberClient(request);
        return request;
    }

    private MockHttpServletRequest callback() {
        MockHttpServletRequest request = new MockHttpServletRequest("GET", "/login/oauth2/code/google");
        request.setSession(session);
        return request;
    }

    @Test
    void webIsTheDefault() {
        start(null);
        assertThat(redirects.successUrl(callback())).isEqualTo("https://bcube.at/auth/oauth-callback");
    }

    @Test
    void appClientReturnsToTheConfiguredAppUri() {
        start("app");
        assertThat(redirects.successUrl(callback())).isEqualTo(APP);
    }

    @Test
    void unknownClientValuesFallBackToTheWeb() {
        start("https://evil.example");
        assertThat(redirects.successUrl(callback())).isEqualTo("https://bcube.at/auth/oauth-callback");
    }

    @Test
    void errorsCarryTheCodeForBothClients() {
        start("app");
        assertThat(redirects.errorUrl(callback(), "oauth")).isEqualTo(APP + "#error=oauth");
        start(null);
        assertThat(redirects.errorUrl(callback(), "oauth_email_unverified"))
                .isEqualTo("https://bcube.at/login#error=oauth_email_unverified");
    }

    @Test
    void theChoiceIsUsedOnceAndAWebStartClearsAnOldAppStart() {
        start("app");
        assertThat(redirects.successUrl(callback())).isEqualTo(APP);
        assertThat(redirects.successUrl(callback())).isEqualTo("https://bcube.at/auth/oauth-callback");

        start("app");
        start(null);
        assertThat(redirects.successUrl(callback())).isEqualTo("https://bcube.at/auth/oauth-callback");
    }

    @Test
    void withoutASessionItIsTheWeb() {
        assertThat(redirects.successUrl(new MockHttpServletRequest())).isEqualTo("https://bcube.at/auth/oauth-callback");
    }

    @Test
    void filterOnlyRunsOnTheAuthorizationEndpoint() throws Exception {
        OAuth2ClientCaptureFilter filter = new OAuth2ClientCaptureFilter(redirects);

        MockHttpServletRequest authorization = new MockHttpServletRequest("GET", "/oauth2/authorization/google");
        authorization.setSession(session);
        authorization.setParameter("client", "app");
        FilterChain chain = mock(FilterChain.class);
        filter.doFilter(authorization, new MockHttpServletResponse(), chain);
        verify(chain).doFilter(org.mockito.ArgumentMatchers.any(), org.mockito.ArgumentMatchers.any());
        assertThat(redirects.successUrl(callback())).isEqualTo(APP);

        MockHttpServletRequest other = new MockHttpServletRequest("GET", "/login/oauth2/code/google");
        other.setSession(session);
        other.setParameter("client", "app");
        filter.doFilter(other, new MockHttpServletResponse(), mock(FilterChain.class));
        assertThat(redirects.successUrl(callback())).isEqualTo("https://bcube.at/auth/oauth-callback");
    }
}
