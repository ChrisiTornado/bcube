package com.bcube.userservice;

import com.bcube.userservice.client.BookingClient;
import com.bcube.userservice.client.PaymentClient;
import com.bcube.userservice.persistance.entity.Role;
import com.bcube.userservice.persistance.entity.User;
import com.bcube.userservice.persistance.repository.UserRepository;
import com.bcube.userservice.security.JwtTokenProvider;
import com.bcube.userservice.service.impl.MailService;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.context.annotation.Import;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.context.bean.override.mockito.MockitoBean;

import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.time.Instant;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.Mockito.when;

/** Consent at sign-up and after a terms change, invoice address, reminder setting, sign-out everywhere, audit log, export. */
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT)
@Import(TestcontainersConfiguration.class)
@ActiveProfiles("test")
class AccountSettingsTest {

    private static final String PASSWORD = "Passw0rd!long";

    @Value("${local.server.port}")
    private int port;
    @Value("${bcube.security.internal-service-key}")
    private String internalKey;
    @Value("${bcube.legal.terms-version}")
    private String termsVersion;
    @Autowired
    private UserRepository users;
    @Autowired
    private PasswordEncoder encoder;
    @Autowired
    private JwtTokenProvider tokens;
    @MockitoBean
    private MailService mailService;
    @MockitoBean
    private PaymentClient paymentClient;
    @MockitoBean
    private BookingClient bookingClient;

    private final HttpClient client = HttpClient.newHttpClient();

    @Test
    void registrationNeedsTheTermsAndTheAgeAndRecordsThem() throws Exception {
        String email = "new-" + UUID.randomUUID() + "@example.com";
        String base = "\"email\":\"" + email + "\",\"password\":\"" + PASSWORD + "\",\"firstName\":\"Max\",\"lastName\":\"Muster\",\"phone\":\"+4366012345678\"";

        assertThat(send("POST", "/api/auth/register", "{" + base + ",\"acceptTerms\":true}", null).statusCode()).isEqualTo(400);
        assertThat(users.findByEmailIgnoreCase(email)).isEmpty();

        HttpResponse<String> registered = send("POST", "/api/auth/register", "{" + base + ",\"acceptTerms\":true,\"confirmAdult\":true}", null);
        assertThat(registered.statusCode()).isEqualTo(200);
        assertThat(registered.body()).contains("\"termsAccepted\":true");
        User user = users.findByEmailIgnoreCase(email).orElseThrow();
        assertThat(user.getTermsVersion()).isEqualTo(termsVersion);
        assertThat(user.getTermsAcceptedAt()).isNotNull();
        assertThat(user.getAdultConfirmedAt()).isNotNull();
    }

    @Test
    void afterATermsChangeTheSignInAsksAgainUntilAccepted() throws Exception {
        User user = newUser(Role.USER);
        user.setTermsVersion("2020-01");
        user.setTermsAcceptedAt(Instant.parse("2020-01-01T00:00:00Z"));
        users.save(user);

        HttpResponse<String> login = login(user.getEmail());
        assertThat(login.body()).contains("\"termsAccepted\":false");
        String token = field(login.body(), "token");

        assertThat(send("POST", "/api/users/me/terms", "{\"acceptTerms\":true,\"confirmAdult\":false}", token).statusCode()).isEqualTo(400);
        HttpResponse<String> accepted = send("POST", "/api/users/me/terms", "{\"acceptTerms\":true,\"confirmAdult\":true}", token);
        assertThat(accepted.statusCode()).isEqualTo(200);
        assertThat(accepted.body()).contains("\"termsAccepted\":true");
        assertThat(login(user.getEmail()).body()).contains("\"termsAccepted\":true");
    }

    @Test
    void theInvoiceAddressIsCompleteOrEmptyAndACompanyNeedsIt() throws Exception {
        User user = newUser(Role.USER);
        String token = tokenOf(user);

        assertThat(send("PUT", "/api/users/me/billing", "{\"company\":\"Muster GmbH\"}", token).statusCode()).isEqualTo(400);
        assertThat(send("PUT", "/api/users/me/billing", "{\"street\":\"Hauptstraße 1\",\"plz\":\"1100\"}", token).statusCode()).isEqualTo(400);

        HttpResponse<String> saved = send("PUT", "/api/users/me/billing",
                "{\"company\":\"Muster GmbH\",\"vatId\":\"atu 1234 5678\",\"street\":\"Hauptstraße 1\",\"plz\":\"1100\",\"city\":\"Wien\",\"country\":\"Österreich\"}", token);
        assertThat(saved.statusCode()).isEqualTo(200);
        assertThat(saved.body()).contains("\"vatId\":\"ATU12345678\"");

        HttpResponse<String> cleared = send("PUT", "/api/users/me/billing", "{}", token);
        assertThat(cleared.statusCode()).isEqualTo(200);
        assertThat(users.findById(user.getId()).orElseThrow().getBillingStreet()).isNull();
    }

    @Test
    void theReminderEmailCanBeSwitchedOff() throws Exception {
        User user = newUser(Role.USER);
        HttpResponse<String> response = send("PUT", "/api/users/me/preferences", "{\"bookingReminders\":false}", tokenOf(user));

        assertThat(response.statusCode()).isEqualTo(200);
        assertThat(users.findById(user.getId()).orElseThrow().isBookingReminders()).isFalse();
    }

    @Test
    void signingOutEverywhereEndsEverySession() throws Exception {
        User user = newUser(Role.USER);
        String phone = field(login(user.getEmail()).body(), "refreshToken");
        HttpResponse<String> laptop = login(user.getEmail());

        assertThat(send("POST", "/api/auth/logout-all", null, field(laptop.body(), "token")).statusCode()).isEqualTo(200);

        assertThat(send("POST", "/api/auth/refresh", "{\"refreshToken\":\"" + phone + "\"}", null).statusCode()).isEqualTo(401);
        assertThat(send("POST", "/api/auth/refresh", "{\"refreshToken\":\"" + field(laptop.body(), "refreshToken") + "\"}", null).statusCode()).isEqualTo(401);
        assertThat(send("POST", "/api/auth/logout-all", null, null).statusCode()).isEqualTo(401);
    }

    @Test
    void servicesRecordAuditEventsThatOnlyAdminsRead() throws Exception {
        User admin = newUser(Role.ADMIN);
        String summary = "Cube „Test " + UUID.randomUUID() + "“ geändert: Preis";
        String event = "{\"actorId\":" + admin.getId() + ",\"action\":\"STUDIO_UPDATED\",\"targetType\":\"STUDIO\",\"targetId\":\"1\",\"summary\":\"" + summary + "\"}";

        assertThat(send("POST", "/internal/audit", event, null).statusCode()).isIn(401, 403);
        HttpRequest withKey = HttpRequest.newBuilder(uri("/internal/audit")).header("Content-Type", "application/json")
                .header("X-Internal-Key", internalKey).POST(HttpRequest.BodyPublishers.ofString(event)).build();
        assertThat(client.send(withKey, HttpResponse.BodyHandlers.ofString()).statusCode()).isEqualTo(204);

        assertThat(send("GET", "/api/admin/audit", null, tokenOf(newUser(Role.USER))).statusCode()).isEqualTo(403);
        HttpResponse<String> log = send("GET", "/api/admin/audit?page=0&size=50", null, tokenOf(admin));
        assertThat(log.statusCode()).isEqualTo(200);
        assertThat(log.body()).contains(summary).contains("\"actorName\":\"Test Person\"");
    }

    @Test
    void theExportHasTheProfileBookingsAndPaymentsButNoPassword() throws Exception {
        User user = newUser(Role.USER);
        when(bookingClient.exportFor(user.getId())).thenReturn(List.of(Map.of("id", 7, "studioName", "bcube Hauptbahnhof")));
        when(paymentClient.exportFor(user.getId())).thenReturn(Map.of("payments", List.of(Map.of("invoiceNumber", "RE-2026-000001"))));

        HttpResponse<String> export = send("GET", "/api/users/me/export", null, tokenOf(user));

        assertThat(export.statusCode()).isEqualTo(200);
        assertThat(export.headers().firstValue("Content-Disposition").orElse("")).contains("bcube-daten.json");
        assertThat(export.body()).contains(user.getEmail()).contains("bcube Hauptbahnhof").contains("RE-2026-000001");
        assertThat(export.body()).doesNotContain(user.getPassword());
    }

    private User newUser(Role role) {
        String email = "settings-" + UUID.randomUUID() + "@example.com";
        return users.save(User.builder().email(email).password(encoder.encode(PASSWORD))
                .firstName("Test").lastName("Person").phone("+4366012345678").role(role)
                .termsVersion(termsVersion).termsAcceptedAt(Instant.now()).adultConfirmedAt(Instant.now()).build());
    }

    private String tokenOf(User user) {
        return tokens.generateToken(user.getEmail(), user.getId(), List.of(user.getRole().name()));
    }

    private HttpResponse<String> login(String email) throws Exception {
        return send("POST", "/api/auth/login", "{\"email\":\"" + email + "\",\"password\":\"" + PASSWORD + "\"}", null);
    }

    private URI uri(String path) {
        return URI.create("http://localhost:" + port + path);
    }

    private HttpResponse<String> send(String method, String path, String json, String token) throws Exception {
        HttpRequest.Builder request = HttpRequest.newBuilder(uri(path)).header("Content-Type", "application/json")
                .method(method, json == null ? HttpRequest.BodyPublishers.noBody() : HttpRequest.BodyPublishers.ofString(json));
        if (token != null) request.header("Authorization", "Bearer " + token);
        return client.send(request.build(), HttpResponse.BodyHandlers.ofString());
    }

    private static String field(String body, String name) {
        Matcher m = Pattern.compile("\"" + name + "\":\"([^\"]+)\"").matcher(body);
        return m.find() ? m.group(1) : null;
    }
}
