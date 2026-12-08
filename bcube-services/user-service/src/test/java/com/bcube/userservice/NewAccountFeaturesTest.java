package com.bcube.userservice;

import com.bcube.userservice.client.PaymentClient;
import com.bcube.userservice.persistance.entity.AuthProvider;
import com.bcube.userservice.persistance.entity.User;
import com.bcube.userservice.persistance.repository.UserRepository;
import com.bcube.userservice.light.LightProfileChangeRepository;
import com.bcube.userservice.security.AppleIdTokenVerifier;
import com.bcube.userservice.service.impl.MailService;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.context.annotation.Import;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.context.bean.override.mockito.MockitoBean;

import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.util.UUID;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.atLeastOnce;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

/** E-mail confirmation, Sign in with Apple and the light profile, over real HTTP. */
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT)
@Import(TestcontainersConfiguration.class)
@ActiveProfiles("test")
class NewAccountFeaturesTest {

    @Value("${local.server.port}")
    private int port;
    @Autowired
    private UserRepository users;
    @Autowired
    private LightProfileChangeRepository lightChanges;
    @MockitoBean
    private MailService mailService;
    @MockitoBean
    private PaymentClient paymentClient;
    @MockitoBean
    private AppleIdTokenVerifier appleVerifier;
    @MockitoBean
    private com.bcube.userservice.security.AppleTokens appleTokens;
    @MockitoBean
    private com.bcube.userservice.client.BookingClient bookingClient;

    private final HttpClient client = HttpClient.newHttpClient();

    // --- E-mail confirmation -----------------------------------------------------------

    @Test
    void aNewEmailAccountGetsNoSessionUntilTheMailedCodeIsEntered() throws Exception {
        String email = "new-" + UUID.randomUUID() + "@example.com";
        HttpResponse<String> registered = register(email);
        assertThat(registered.statusCode()).isEqualTo(200);
        assertThat(registered.body()).contains("\"codeValidMinutes\":15").doesNotContain("\"token\"", "refreshToken");
        verify(mailService, never()).sendWelcomeEmail(eq(email), anyString());

        // The password alone does not get in, neither does a wrong code.
        HttpResponse<String> login = login(email);
        assertThat(login.statusCode()).isEqualTo(403);
        assertThat(login.body()).contains("\"verificationRequired\":true").doesNotContain("\"token\"");
        String code = mailedCode(email);
        String wrong = code.equals("000000") ? "111111" : "000000";
        assertThat(verifyEmail(email, wrong).statusCode()).isEqualTo(422);

        HttpResponse<String> confirmed = verifyEmail(email, code);
        assertThat(confirmed.statusCode()).isEqualTo(200);
        assertThat(confirmed.body()).contains("\"emailVerified\":true", "\"token\"");
        long id = Long.parseLong(number(confirmed.body(), "id"));
        verify(mailService).sendWelcomeEmail(eq(email), anyString());
        verify(paymentClient).grantWelcomeVoucher(eq(id), anyString(), anyString());
        assertThat(login(email).statusCode()).isEqualTo(200);
        assertThat(verifyEmail(email, code).statusCode()).as("used once").isEqualTo(422);
    }

    @Test
    void theCodeIsValidForFifteenMinutes() throws Exception {
        String email = "expired-" + UUID.randomUUID() + "@example.com";
        register(email);
        String code = mailedCode(email);
        User user = users.findByEmailIgnoreCase(email).orElseThrow();
        assertThat(user.getEmailCodeExpiresAt()).isBetween(java.time.Instant.now().plusSeconds(14 * 60), java.time.Instant.now().plusSeconds(15 * 60));
        user.setEmailCodeExpiresAt(java.time.Instant.now().minusSeconds(1));
        users.save(user);

        assertThat(verifyEmail(email, code).statusCode()).isEqualTo(410);
        // Signing in again with the password sends a fresh code.
        assertThat(login(email).statusCode()).isEqualTo(403);
        String fresh = mailedCode(email);
        assertThat(verifyEmail(email, fresh).statusCode()).isEqualTo(200);
    }

    @Test
    void theCodeLocksAfterFiveWrongTries() throws Exception {
        String email = "locked-" + UUID.randomUUID() + "@example.com";
        register(email);
        String code = mailedCode(email);
        String wrong = code.equals("000000") ? "111111" : "000000";
        for (int i = 0; i < 5; i++) {
            verifyEmail(email, wrong);
        }
        // Even the right code no longer works: a new one has to be requested.
        assertThat(verifyEmail(email, code).statusCode()).isEqualTo(422);
        assertThat(send("POST", "/api/auth/verify-email/resend", "{\"email\":\"" + email + "\"}", null).statusCode()).isEqualTo(200);
        assertThat(verifyEmail(email, mailedCode(email)).statusCode()).isEqualTo(200);
    }

    @Test
    void resendingAnswersTheSameForUnknownAddresses() throws Exception {
        assertThat(send("POST", "/api/auth/verify-email/resend", "{\"email\":\"nobody-" + UUID.randomUUID() + "@example.com\"}", null).statusCode())
                .isEqualTo(200);
        assertThat(verifyEmail("nobody-" + UUID.randomUUID() + "@example.com", "123456").statusCode()).isEqualTo(422);
    }

    @Test
    void aNewAddressCountsOnlyOnceItsCodeIsEntered() throws Exception {
        String email = "change-" + UUID.randomUUID() + "@example.com";
        String token = field(signUp(email).body(), "token");
        long id = users.findByEmailIgnoreCase(email).orElseThrow().getId();
        String newEmail = "changed-" + UUID.randomUUID() + "@example.com";

        HttpResponse<String> saved = send("PUT", "/api/users/me", "{\"id\":" + id + ",\"email\":\"" + newEmail + "\",\"firstName\":\"Test\","
                + "\"lastName\":\"Person\",\"phone\":\"+4366012345678\",\"street\":\"Teststraße 1\",\"plz\":\"1010\","
                + "\"city\":\"Wien\",\"country\":\"Österreich\"}", token);
        assertThat(saved.statusCode()).as(saved.body()).isEqualTo(200);
        // Still the old address, still confirmed and signed in; the new one waits for its code.
        assertThat(saved.body()).contains("\"email\":\"" + email + "\"", "\"pendingEmail\":\"" + newEmail + "\"", "\"emailVerified\":true");
        assertThat(login(email).statusCode()).isEqualTo(200);

        HttpResponse<String> confirmed = send("POST", "/api/users/me/email-change/confirm", "{\"code\":\"" + mailedCode(newEmail) + "\"}", token);
        assertThat(confirmed.statusCode()).as(confirmed.body()).isEqualTo(200);
        assertThat(confirmed.body()).contains("\"email\":\"" + newEmail + "\"", "\"pendingEmail\":null");
        assertThat(login(newEmail).statusCode()).isEqualTo(200);
    }

    // --- Sign in with Apple ----------------------------------------------------------------

    @Test
    void appleCreatesAConfirmedAccountAndSignsInAgain() throws Exception {
        String email = "apple-" + UUID.randomUUID() + "@privaterelay.appleid.com";
        when(appleVerifier.verify("apple-token", "nonce-1")).thenReturn(new AppleIdTokenVerifier.AppleIdentity("sub-1", email, true, "at.bcube.app"));

        String body = "{\"identityToken\":\"apple-token\",\"nonce\":\"nonce-1\",\"firstName\":\"Ada\",\"lastName\":\"Apple\"}";
        HttpResponse<String> first = send("POST", "/api/auth/apple", body, null);
        assertThat(first.statusCode()).isEqualTo(200);
        assertThat(first.body()).contains("\"authProvider\":\"APPLE\"", "\"emailVerified\":true", "\"profileComplete\":false");
        User user = users.findByEmailIgnoreCase(email).orElseThrow();
        assertThat(user.getFirstName()).isEqualTo("Ada");
        verify(mailService).sendWelcomeEmail(eq(email), anyString());

        // Apple sends the name only the first time; signing in again keeps the account.
        HttpResponse<String> again = send("POST", "/api/auth/apple", "{\"identityToken\":\"apple-token\",\"nonce\":\"nonce-1\"}", null);
        assertThat(again.statusCode()).isEqualTo(200);
        assertThat(field(again.body(), "id") == null ? number(again.body(), "id") : field(again.body(), "id")).isEqualTo(String.valueOf(user.getId()));
    }

    @Test
    void appleTakesOverAnEmailAccountWithTheSameAddress() throws Exception {
        String email = "takeover-" + UUID.randomUUID() + "@example.com";
        register(email);
        when(appleVerifier.verify("t2", "n2")).thenReturn(new AppleIdTokenVerifier.AppleIdentity("sub-2", email, true, "at.bcube.app"));

        assertThat(send("POST", "/api/auth/apple", "{\"identityToken\":\"t2\",\"nonce\":\"n2\"}", null).statusCode()).isEqualTo(200);
        User user = users.findByEmailIgnoreCase(email).orElseThrow();
        assertThat(user.getAuthProvider()).isEqualTo(AuthProvider.APPLE);
        assertThat(user.isEmailVerified()).isTrue();
        // The old password no longer works.
        assertThat(send("POST", "/api/auth/login", "{\"email\":\"" + email + "\",\"password\":\"Passw0rd!123\"}", null).statusCode()).isEqualTo(422);
    }

    @Test
    void deletingAnAppleAccountRevokesItsAppleToken() throws Exception {
        String email = "revoke-" + UUID.randomUUID() + "@privaterelay.appleid.com";
        when(appleVerifier.verify("t4", "n4")).thenReturn(new AppleIdTokenVerifier.AppleIdentity("sub-4", email, true, "at.bcube.web"));
        when(appleTokens.exchange("code-4", "at.bcube.web", true)).thenReturn(java.util.Optional.of("sealed-refresh"));

        HttpResponse<String> signIn = send("POST", "/api/auth/apple",
                "{\"identityToken\":\"t4\",\"nonce\":\"n4\",\"authorizationCode\":\"code-4\",\"web\":true}", null);
        assertThat(signIn.statusCode()).isEqualTo(200);
        User user = users.findByEmailIgnoreCase(email).orElseThrow();
        assertThat(user.getAppleRefreshToken()).isEqualTo("sealed-refresh");
        assertThat(user.getAppleClientId()).isEqualTo("at.bcube.web");

        HttpResponse<String> deleted = send("DELETE", "/api/users/me", null, field(signIn.body(), "token"));
        assertThat(deleted.statusCode()).as(deleted.body()).isEqualTo(200);
        verify(appleTokens).revoke("sealed-refresh", "at.bcube.web");
        assertThat(users.findByEmailIgnoreCase(email)).isEmpty();
    }

    @Test
    void appleWithoutAConfirmedAddressIsRefused() throws Exception {
        when(appleVerifier.verify("t3", "n3")).thenReturn(new AppleIdTokenVerifier.AppleIdentity("sub-3", null, false, "at.bcube.app"));
        assertThat(send("POST", "/api/auth/apple", "{\"identityToken\":\"t3\",\"nonce\":\"n3\"}", null).statusCode()).isEqualTo(422);
    }

    // --- Light profile -------------------------------------------------------------------

    @Test
    void theLightProfileIsStoredWithItsHistory() throws Exception {
        String email = "light-" + UUID.randomUUID() + "@example.com";
        HttpResponse<String> registered = signUp(email);
        String token = field(registered.body(), "token");
        long id = Long.parseLong(number(registered.body(), "id"));

        assertThat(send("GET", "/api/users/light-rules", null, null).body()).contains("\"colorTemMax\":9000");
        assertThat(send("GET", "/api/users/me/light-profile", null, token).body()).contains("\"saved\":false", "\"brightness\":70");

        String warm = "{\"brightness\":40,\"mode\":\"white\",\"colorTem\":3000,\"color\":{\"r\":255,\"g\":135,\"b\":40},\"scene\":\"sunset\"}";
        assertThat(send("PUT", "/api/users/me/light-profile", warm, token).statusCode()).isEqualTo(200);
        assertThat(send("PUT", "/api/users/me/light-profile", warm, token).statusCode()).isEqualTo(200); // unchanged
        String red = warm.replace("\"white\"", "\"color\"").replace("\"r\":255,\"g\":135", "\"r\":255,\"g\":0");
        assertThat(send("PUT", "/api/users/me/light-profile", red, token).statusCode()).isEqualTo(200);

        assertThat(send("GET", "/api/users/me/light-profile", null, token).body()).contains("\"saved\":true", "\"mode\":\"color\"", "\"g\":0");
        assertThat(lightChanges.findAllByUserIdOrderByChangedAtAsc(id)).hasSize(2);

        String tooBright = warm.replace("\"brightness\":40", "\"brightness\":140");
        assertThat(send("PUT", "/api/users/me/light-profile", tooBright, token).statusCode()).isEqualTo(400);
        assertThat(send("GET", "/api/users/me/light-profile", null, null).statusCode()).isEqualTo(401);
    }

    // --- Language ----------------------------------------------------------------------------

    @Test
    void theLanguageBelongsToTheAccountAndSigningInDoesNotChangeIt() throws Exception {
        String email = "lang-" + UUID.randomUUID() + "@example.com";
        HttpResponse<String> registered = signUp(email);
        String token = field(registered.body(), "token");
        long id = Long.parseLong(number(registered.body(), "id"));

        HttpResponse<String> chosen = send("PUT", "/api/users/me/language", "{\"language\":\"en\"}", token);
        assertThat(chosen.statusCode()).isEqualTo(200);
        assertThat(chosen.body()).contains("\"language\":\"en\"");

        // Signing in with a German client keeps the chosen language and tells the client about it.
        HttpRequest login = HttpRequest.newBuilder(URI.create("http://localhost:" + port + "/api/auth/login"))
                .header("Content-Type", "application/json").header("Accept-Language", "de")
                .POST(HttpRequest.BodyPublishers.ofString("{\"email\":\"" + email + "\",\"password\":\"Passw0rd!123\"}")).build();
        assertThat(client.send(login, HttpResponse.BodyHandlers.ofString()).body()).contains("\"language\":\"en\"");
        assertThat(send("GET", "/api/users/" + id, null, token).body()).contains("\"language\":\"en\"");

        assertThat(send("PUT", "/api/users/me/language", "{\"language\":\"fr\"}", token).statusCode()).isEqualTo(400);
    }

    // --- helpers --------------------------------------------------------------------------

    private HttpResponse<String> register(String email) throws Exception {
        return send("POST", "/api/auth/register", "{\"email\":\"" + email + "\",\"password\":\"Passw0rd!123\",\"firstName\":\"Test\","
                + "\"lastName\":\"Person\",\"phone\":\"+4366012345678\",\"street\":\"Teststraße 1\",\"plz\":\"1010\","
                + "\"city\":\"Wien\",\"country\":\"Österreich\",\"acceptTerms\":true,\"confirmAdult\":true}", null);
    }

    /** Registers and enters the mailed code: the signed-in response. */
    private HttpResponse<String> signUp(String email) throws Exception {
        register(email);
        HttpResponse<String> confirmed = verifyEmail(email, mailedCode(email));
        assertThat(confirmed.statusCode()).isEqualTo(200);
        return confirmed;
    }

    private HttpResponse<String> verifyEmail(String email, String code) throws Exception {
        return send("POST", "/api/auth/verify-email", "{\"email\":\"" + email + "\",\"code\":\"" + code + "\"}", null);
    }

    private HttpResponse<String> login(String email) throws Exception {
        return send("POST", "/api/auth/login", "{\"email\":\"" + email + "\",\"password\":\"Passw0rd!123\"}", null);
    }

    private String mailedCode(String email) {
        ArgumentCaptor<String> code = ArgumentCaptor.forClass(String.class);
        verify(mailService, atLeastOnce()).sendEmailVerificationCode(eq(email), anyString(), code.capture());
        return code.getValue();
    }

    private HttpResponse<String> send(String method, String path, String json, String token) throws Exception {
        HttpRequest.Builder request = HttpRequest.newBuilder(URI.create("http://localhost:" + port + path))
                .header("Content-Type", "application/json")
                .method(method, json == null ? HttpRequest.BodyPublishers.noBody() : HttpRequest.BodyPublishers.ofString(json));
        if (token != null) {
            request.header("Authorization", "Bearer " + token);
        }
        return client.send(request.build(), HttpResponse.BodyHandlers.ofString());
    }

    private static String field(String body, String name) {
        Matcher m = Pattern.compile("\"" + name + "\":\"([^\"]+)\"").matcher(body);
        return m.find() ? m.group(1) : null;
    }

    private static String number(String body, String name) {
        Matcher m = Pattern.compile("\"" + name + "\":(\\d+)").matcher(body);
        return m.find() ? m.group(1) : null;
    }
}
