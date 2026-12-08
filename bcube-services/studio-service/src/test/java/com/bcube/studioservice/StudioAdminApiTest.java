package com.bcube.studioservice;

import com.bcube.security.test.TestTokens;
import org.junit.jupiter.api.Test;
import com.bcube.studioservice.persistance.entity.Studio;
import com.bcube.studioservice.persistance.repository.StudioRepository;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.context.annotation.Import;
import org.springframework.test.context.ActiveProfiles;
import tools.jackson.databind.JsonNode;
import tools.jackson.databind.json.JsonMapper;
import tools.jackson.databind.node.ObjectNode;

import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;

import static org.assertj.core.api.Assertions.assertThat;

/**
 * Admin changes over HTTP: a hand-placed position, the active flag and the admin list. Never
 * geocodes (no network): coordinates are sent, or the address stays the same.
 */
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT)
@Import(TestcontainersConfiguration.class)
@ActiveProfiles("test")
class StudioAdminApiTest {

    @Value("${local.server.port}")
    private int port;

    @Autowired
    private StudioRepository studioRepository;

    private final HttpClient client = HttpClient.newHttpClient();
    private final JsonMapper json = JsonMapper.builder().build();
    private final String admin = TestTokens.user(1L, "ADMIN");

    private HttpResponse<String> send(String method, String path, String body) throws Exception {
        HttpRequest.Builder request = HttpRequest.newBuilder(URI.create("http://localhost:" + port + path))
                .header("Content-Type", "application/json")
                .header("Authorization", "Bearer " + admin)
                .method(method, body == null ? HttpRequest.BodyPublishers.noBody() : HttpRequest.BodyPublishers.ofString(body));
        return client.send(request.build(), HttpResponse.BodyHandlers.ofString());
    }

    private JsonNode data(HttpResponse<String> response) {
        assertThat(response.statusCode()).as(response.body()).isEqualTo(200);
        return json.readTree(response.body()).get("data");
    }

    /** The seeded studio as an update request: same address, no images. */
    private ObjectNode updateOfSeededStudio() throws Exception {
        JsonNode studio = data(send("GET", "/api/studios/1/summary", null));
        ObjectNode update = json.createObjectNode();
        for (String field : new String[]{"smartlockId", "name", "description", "street", "plz", "city", "country", "hourlyRateCents"}) {
            update.set(field, studio.get(field));
        }
        return update;
    }

    private static boolean containsStudio(JsonNode page, long id) {
        for (JsonNode studio : page.get("content")) {
            if (studio.get("id").asLong() == id) return true;
        }
        return false;
    }

    @Test
    void createKeepsTheSentPosition() throws Exception {
        JsonNode created = data(send("POST", "/api/admin/studios", """
                {"smartlockId":42,"name":"Pin-Test","description":"d","street":"Irgendwo 1","plz":1010,
                 "city":"Wien","country":"Österreich","hourlyRateCents":1500,"latitude":48.2,"longitude":16.37}"""));

        assertThat(created.get("latitude").asDouble()).isEqualTo(48.2);
        assertThat(created.get("longitude").asDouble()).isEqualTo(16.37);
        assertThat(created.get("isActive").asBoolean()).isTrue();
    }

    @Test
    void onlyOneCoordinateIsRejected() throws Exception {
        ObjectNode update = updateOfSeededStudio();
        update.put("latitude", 48.0);

        assertThat(send("PUT", "/api/admin/studios/1", update.toString()).statusCode()).isEqualTo(400);
    }

    @Test
    void aMovedPinSurvivesLaterSavesWithTheSameAddress() throws Exception {
        JsonNode before = data(send("GET", "/api/studios/1/summary", null));
        try {
            ObjectNode moved = updateOfSeededStudio();
            moved.put("latitude", 48.123);
            moved.put("longitude", 16.456);
            data(send("PUT", "/api/admin/studios/1", moved.toString()));

            ObjectNode priceOnly = updateOfSeededStudio();
            priceOnly.put("hourlyRateCents", 1234);
            JsonNode saved = data(send("PUT", "/api/admin/studios/1", priceOnly.toString()));

            assertThat(saved.get("latitude").asDouble()).isEqualTo(48.123);
            assertThat(saved.get("longitude").asDouble()).isEqualTo(16.456);
        } finally {
            ObjectNode restore = updateOfSeededStudio();
            restore.set("hourlyRateCents", before.get("hourlyRateCents"));
            restore.set("latitude", before.get("latitude"));
            restore.set("longitude", before.get("longitude"));
            send("PUT", "/api/admin/studios/1", restore.toString());
        }
    }

    @Test
    void anInactiveCubeIsHiddenFromVisitorsButNotFromAdmins() throws Exception {
        try {
            ObjectNode deactivate = updateOfSeededStudio();
            deactivate.put("isActive", false);
            assertThat(data(send("PUT", "/api/admin/studios/1", deactivate.toString())).get("isActive").asBoolean()).isFalse();

            // Leaving the flag out keeps it.
            assertThat(data(send("PUT", "/api/admin/studios/1", updateOfSeededStudio().toString())).get("isActive").asBoolean()).isFalse();

            assertThat(containsStudio(data(send("GET", "/api/studios/page?size=50", null)), 1)).isFalse();
            assertThat(containsStudio(data(send("GET", "/api/admin/studios/page?size=50", null)), 1)).isTrue();
            // Details stay readable: existing bookings still show their cube.
            assertThat(send("GET", "/api/studios/1", null).statusCode()).isEqualTo(200);
        } finally {
            ObjectNode activate = updateOfSeededStudio();
            activate.put("isActive", true);
            send("PUT", "/api/admin/studios/1", activate.toString());
        }
    }

    @Test
    void theAdminListNeedsAnAdmin() throws Exception {
        HttpResponse<String> asUser = client.send(
                HttpRequest.newBuilder(URI.create("http://localhost:" + port + "/api/admin/studios/page"))
                        .header("Authorization", "Bearer " + TestTokens.user(2L, "USER")).GET().build(),
                HttpResponse.BodyHandlers.ofString());
        assertThat(asUser.statusCode()).isEqualTo(403);
    }

    @Test
    void detailsAndEquipmentAreSavedAndTheAccessInstructionsOnlyShownToAdmins() throws Exception {
        ObjectNode update = updateOfSeededStudio();
        update.put("capacity", 4).put("sizeSqm", 18).put("houseRules", "Nicht rauchen.")
                .put("accessInstructions", "Hintereingang, 2. Stock");
        update.putArray("equipment")
                .add(json.createObjectNode().put("category", "MICROPHONE").put("name", "Neumann U87 Ai"))
                .add(json.createObjectNode().put("category", "INTERFACE").put("name", " DAD AX32 "));
        data(send("PUT", "/api/admin/studios/1", update.toString()));

        JsonNode asAdmin = data(send("GET", "/api/studios/1", null));
        assertThat(asAdmin.get("capacity").asInt()).isEqualTo(4);
        assertThat(asAdmin.get("sizeSqm").asInt()).isEqualTo(18);
        assertThat(asAdmin.get("houseRules").asText()).isEqualTo("Nicht rauchen.");
        assertThat(asAdmin.get("accessInstructions").asText()).isEqualTo("Hintereingang, 2. Stock");
        assertThat(asAdmin.get("equipment").get(1).get("name").asText()).isEqualTo("DAD AX32");

        HttpResponse<String> visitor = client.send(HttpRequest.newBuilder(
                URI.create("http://localhost:" + port + "/api/studios/1")).GET().build(), HttpResponse.BodyHandlers.ofString());
        JsonNode asVisitor = data(visitor);
        assertThat(asVisitor.get("equipment").get(0).get("category").asText()).isEqualTo("MICROPHONE");
        assertThat(asVisitor.get("accessInstructions").isNull()).isTrue();

        // A client that doesn't send the details keeps them; empty values clear them.
        data(send("PUT", "/api/admin/studios/1", updateOfSeededStudio().toString()));
        assertThat(data(send("GET", "/api/studios/1", null)).get("equipment").size()).isEqualTo(2);
        ObjectNode clear = updateOfSeededStudio();
        clear.put("capacity", 0).put("houseRules", "").put("accessInstructions", " ");
        clear.putArray("equipment");
        JsonNode cleared = data(send("PUT", "/api/admin/studios/1", clear.toString()));
        assertThat(cleared.get("capacity").isNull()).isTrue();
        assertThat(cleared.get("houseRules").isNull()).isTrue();
        assertThat(cleared.get("accessInstructions").isNull()).isTrue();
        assertThat(cleared.get("equipment").size()).isZero();
    }

    @Test
    void theLimitsAndCategoriesComeFromTheRules() throws Exception {
        JsonNode rules = data(send("GET", "/api/studios/rules", null));
        assertThat(rules.get("equipmentCategories").get(0).get("key").asText()).isEqualTo("MICROPHONE");
        assertThat(rules.get("equipmentCategories").get(0).get("label").asText()).isEqualTo("Mikrofone");
        int max = rules.get("maxCapacity").asInt();

        ObjectNode tooMany = updateOfSeededStudio();
        tooMany.put("capacity", max + 1);
        assertThat(send("PUT", "/api/admin/studios/1", tooMany.toString()).statusCode()).isEqualTo(400);

        ObjectNode unknown = updateOfSeededStudio();
        unknown.putArray("equipment").add(json.createObjectNode().put("category", "SPACESHIP").put("name", "x"));
        assertThat(send("PUT", "/api/admin/studios/1", unknown.toString()).statusCode()).isEqualTo(400);
    }

    @Test
    void theAccessInstructionsAreServedToServicesWithTheKey() throws Exception {
        ObjectNode update = updateOfSeededStudio();
        update.put("accessInstructions", "Tür links");
        data(send("PUT", "/api/admin/studios/1", update.toString()));

        HttpResponse<String> withKey = client.send(HttpRequest.newBuilder(
                        URI.create("http://localhost:" + port + "/internal/studios/1/access-info"))
                .header("X-Internal-Key", "test-internal-key").GET().build(), HttpResponse.BodyHandlers.ofString());
        assertThat(data(withKey).get("accessInstructions").asText()).isEqualTo("Tür links");

        assertThat(send("GET", "/internal/studios/1/access-info", null).statusCode()).isIn(401, 403);
    }

    @Test
    void theImageCountComesFromTheRulesAndIsEnforced() throws Exception {
        HttpResponse<String> rules = send("GET", "/api/studios/rules", null);
        assertThat(rules.statusCode()).isEqualTo(200);
        assertThat(data(rules).get("imageCount").asInt()).isEqualTo(5);

        ObjectNode update = updateOfSeededStudio();
        update.putArray("images").add("AQID").add("AQID");
        HttpResponse<String> response = send("PUT", "/api/admin/studios/1", update.toString());
        assertThat(response.statusCode()).isEqualTo(400);
        assertThat(response.body()).contains("Es müssen genau 5 Cubebilder hochgeladen werden");
    }
}
