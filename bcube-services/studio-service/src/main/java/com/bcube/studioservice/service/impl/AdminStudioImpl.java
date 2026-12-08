package com.bcube.studioservice.service.impl;

import com.bcube.security.AuditLog;
import com.bcube.studioservice.client.BookingClient;
import com.bcube.studioservice.exception.GeocodingException;
import com.bcube.studioservice.persistance.entity.Studio;
import com.bcube.studioservice.persistance.repository.StudioRepository;
import com.bcube.studioservice.persistance.repository.StudioEquipmentRepository;
import com.bcube.studioservice.persistance.entity.StudioEquipment;
import com.bcube.studioservice.service.dto.EquipmentItem;
import com.bcube.studioservice.service.AdminStudioService;
import com.bcube.studioservice.service.dto.request.CreateStudioRequest;
import com.bcube.studioservice.service.dto.request.UpdateStudioRequest;
import com.bcube.studioservice.service.dto.response.DeleteResponse;
import com.bcube.studioservice.service.dto.response.StudioResponse;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.json.JSONArray;
import org.json.JSONObject;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;
import com.bcube.studioservice.config.StudioRules;

import java.util.Objects;
import java.net.URI;
import java.net.URLEncoder;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.time.Duration;
import java.util.List;
import java.util.Optional;

@Slf4j
@Service
@RequiredArgsConstructor
public class AdminStudioImpl implements AdminStudioService {
    private final StudioRepository studioRepository;
    private final BookingClient bookingClient;
    private final StudioImageService studioImageService;
    private final StudioMapper studioMapper;
    private final StudioRules studioRules;
    private final StudioEquipmentRepository equipmentRepository;
    private final AuditLog auditLog;

    @Override
    @Transactional
    public StudioResponse createStudio(CreateStudioRequest createStudioRequest) {
        requireDetails(createStudioRequest.getCapacity(), createStudioRequest.getSizeSqm(), createStudioRequest.getEquipment());
        // 1. Adresse zusammenbauen
        String fullAddress = String.format("%s, %d %s, %s",
                createStudioRequest.getStreet(),
                createStudioRequest.getPlz(),
                createStudioRequest.getCity(),
                createStudioRequest.getCountry());

        // 2. Position: vom Admin gesetzt, sonst aus der Adresse
        double[] position = requestedPosition(createStudioRequest.getLatitude(), createStudioRequest.getLongitude());
        if (position == null) {
            position = geocodeCoordinates(fullAddress);
        }
        Double latitude = position[0];
        Double longitude = position[1];

        requireImageCount(createStudioRequest.getImages());
        List<byte[]> images = StudioImageMapper.normalizeImages(
                createStudioRequest.getImages(),
                createStudioRequest.getImage()
        );

        // 3. Studio-Entity bauen
        Studio studio = Studio.builder()
                .smartlockId(createStudioRequest.getSmartlockId())
                .name(createStudioRequest.getName())
                .description(createStudioRequest.getDescription())
                .street(createStudioRequest.getStreet())
                .plz(createStudioRequest.getPlz())
                .city(createStudioRequest.getCity())
                .country(createStudioRequest.getCountry())
                .isActive(true)
                .latitude(latitude)
                .longitude(longitude)
                .hourlyRateCents(createStudioRequest.getHourlyRateCents())
                .capacity(positiveOrNull(createStudioRequest.getCapacity()))
                .sizeSqm(positiveOrNull(createStudioRequest.getSizeSqm()))
                .houseRules(textOrNull(createStudioRequest.getHouseRules()))
                .accessInstructions(textOrNull(createStudioRequest.getAccessInstructions()))
                .build();

        // 4. speichern (Bilder werden skaliert und in studio_images abgelegt)
        Studio saved = studioRepository.save(studio);
        studioImageService.replaceImages(saved.getId(), images);
        if (createStudioRequest.getEquipment() != null) {
            replaceEquipment(saved.getId(), createStudioRequest.getEquipment());
        }

        auditLog.record("STUDIO_CREATED", "STUDIO", saved.getId(), "Cube „" + saved.getName() + "“ angelegt");

        // 5. StudioResponse zurückgeben
        return studioMapper.toDetail(saved, studioImageService.imagesOf(saved.getId()), true);
    }

    @Override
    @Transactional
    public DeleteResponse deleteStudio(long id, String token) {
        Optional<Studio> deletingStudio = studioRepository.findById(id);
        if (deletingStudio.isEmpty()) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Studio nicht gefunden");
        }

        // Bookings are cleaned up (Nuki revoke + refund where paid) before the studio itself is
        // removed - if this fails, the exception propagates and the studio is NOT deleted, rather
        // than silently leaving its bookings orphaned (pointing at a studio that no longer exists).
        bookingClient.deleteBookingsForStudio(id, token);

        studioRepository.delete(deletingStudio.get());
        auditLog.record("STUDIO_DELETED", "STUDIO", id, "Cube „" + deletingStudio.get().getName() + "“ gelöscht");
        return new DeleteResponse(true);
    }

    @Override
    @Transactional
    public StudioResponse updateStudio(long id, UpdateStudioRequest request, String token) {
        requireDetails(request.getCapacity(), request.getSizeSqm(), request.getEquipment());
        // 1. Bestehendes Studio aus DB holen
        Studio studio = studioRepository.findById(id)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Studio nicht gefunden mit ID: " + id));
        boolean wasActive = studio.isActive();
        Long previousLock = studio.getSmartlockId();
        Integer previousRate = studio.getHourlyRateCents();

        // 2. Adresse zusammensetzen für Geocoding
        String fullAddress = String.format("%s, %d %s, %s",
                request.getStreet(),
                request.getPlz(),
                request.getCity(),
                request.getCountry());

        // 3. Position: vom Admin gesetzt; sonst neu bestimmen, wenn sich die Adresse geändert hat
        double[] position = requestedPosition(request.getLatitude(), request.getLongitude());
        boolean addressChanged = !Objects.equals(studio.getStreet(), request.getStreet())
                || studio.getPlz() != request.getPlz()
                || !Objects.equals(studio.getCity(), request.getCity())
                || !Objects.equals(studio.getCountry(), request.getCountry())
                || studio.getLatitude() == null || studio.getLongitude() == null;
        if (position == null && addressChanged) {
            position = geocodeCoordinates(fullAddress);
        }
        Double latitude = position != null ? position[0] : studio.getLatitude();
        Double longitude = position != null ? position[1] : studio.getLongitude();

        // 4. Felder aktualisieren. Another lock: the upcoming bookings move first (new codes on the
        // new lock, old ones revoked); if that fails, the cube keeps its old lock.
        // No smartlock in the request keeps the current one (a cube with bookings needs its lock).
        if (request.getSmartlockId() != null && !Objects.equals(studio.getSmartlockId(), request.getSmartlockId())) {
            bookingClient.moveBookingsToSmartlock(studio.getId(), request.getSmartlockId(), token);
            studio.setSmartlockId(request.getSmartlockId());
        }
        studio.setName(request.getName());
        studio.setDescription(request.getDescription());
        studio.setStreet(request.getStreet());
        studio.setPlz(request.getPlz());
        studio.setCity(request.getCity());
        studio.setCountry(request.getCountry());
        studio.setLatitude(latitude);
        studio.setLongitude(longitude);
        studio.setHourlyRateCents(request.getHourlyRateCents());
        if (request.getIsActive() != null) {
            studio.setActive(request.getIsActive());
        }
        // Details: null keeps (a client that doesn't know them yet), blank / 0 / [] clears.
        if (request.getCapacity() != null) {
            studio.setCapacity(positiveOrNull(request.getCapacity()));
        }
        if (request.getSizeSqm() != null) {
            studio.setSizeSqm(positiveOrNull(request.getSizeSqm()));
        }
        if (request.getHouseRules() != null) {
            studio.setHouseRules(textOrNull(request.getHouseRules()));
        }
        if (request.getAccessInstructions() != null) {
            studio.setAccessInstructions(textOrNull(request.getAccessInstructions()));
        }
        if (request.getEquipment() != null) {
            replaceEquipment(studio.getId(), request.getEquipment());
        }

        requireImageCount(request.getImages());
        List<byte[]> images = StudioImageMapper.normalizeImages(request.getImages(), request.getImage());
        if (!images.isEmpty()) {
            studioImageService.replaceImages(studio.getId(), images);
        }

        // 5. speichern
        Studio updated = studioRepository.save(studio);
        auditLog.record("STUDIO_UPDATED", "STUDIO", id, "Cube „" + updated.getName() + "“ geändert" + changes(wasActive, previousLock, previousRate, updated));

        // 6. Response zurückgeben
        return studioMapper.toDetail(updated, studioImageService.imagesOf(updated.getId()), true);
    }

    /** The admin's pin: both coordinates, or null when none were sent. Only one is a mistake. */
    private static double[] requestedPosition(Double latitude, Double longitude) {
        if (latitude == null && longitude == null) {
            return null;
        }
        if (latitude == null || longitude == null) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Breiten- und Längengrad nur gemeinsam angeben");
        }
        return new double[]{latitude, longitude};
    }

    /** Nominatim's usage policy asks for an identifying User-Agent; see geocoding.user-agent. */
    @Value("${geocoding.user-agent}")
    private String geocodingUserAgent;

    @Value("${geocoding.url}")
    private String geocodingUrl;

    private static final HttpClient GEOCODING_HTTP_CLIENT = HttpClient.newBuilder()
            .connectTimeout(Duration.ofSeconds(3))
            .build();

    private double[] geocodeCoordinates(String address) {
        try {
            String encodedAddress = URLEncoder.encode(address, StandardCharsets.UTF_8)
                    .replace("+", "%20");

            String url = geocodingUrl + "?q=" + encodedAddress + "&format=json&limit=1";
            log.debug("Geocoding request URL: {}", url);

            HttpRequest request = HttpRequest.newBuilder()
                    .uri(URI.create(url))
                    .header("User-Agent", geocodingUserAgent)
                    .header("Accept", "application/json")
                    .timeout(Duration.ofSeconds(5))
                    .build();

            HttpResponse<String> response = GEOCODING_HTTP_CLIENT.send(request, HttpResponse.BodyHandlers.ofString());
            log.debug("Geocoding response body: {}", response.body());

            JSONArray results = new JSONArray(response.body());

            if (results.isEmpty()) {
                throw new IllegalArgumentException("Address not found: " + address);
            }

            JSONObject location = results.getJSONObject(0);
            double lat = Double.parseDouble(location.getString("lat"));
            double lon = Double.parseDouble(location.getString("lon"));

            return new double[]{lat, lon};
        } catch (Exception e) {
            throw new GeocodingException("Geocoding fehlgeschlagen für Adresse: " + address);
        }
    }

    /** What an admin will want to find again: switched on/off, another lock, another price. */
    private static String changes(boolean wasActive, Long previousLock, Integer previousRate, Studio now) {
        List<String> notes = new java.util.ArrayList<>();
        if (wasActive != now.isActive()) {
            notes.add(now.isActive() ? "buchbar" : "nicht buchbar");
        }
        if (!Objects.equals(previousLock, now.getSmartlockId())) {
            notes.add("Schloss " + previousLock + " → " + now.getSmartlockId());
        }
        if (!Objects.equals(previousRate, now.getHourlyRateCents())) {
            notes.add("Stundensatz " + euros(previousRate) + " → " + euros(now.getHourlyRateCents()));
        }
        return notes.isEmpty() ? "" : " (" + String.join(", ", notes) + ")";
    }

    private static String euros(Integer cents) {
        return cents == null ? "–" : String.format(java.util.Locale.GERMAN, "%.2f €", cents / 100.0);
    }

    private void replaceEquipment(Long studioId, List<EquipmentItem> equipment) {
        equipmentRepository.deleteByStudioId(studioId);
        for (int i = 0; i < equipment.size(); i++) {
            EquipmentItem item = equipment.get(i);
            equipmentRepository.save(StudioEquipment.builder()
                    .studioId(studioId).position(i).category(item.category()).name(item.name().trim()).build());
        }
    }

    /** The limits from {@link StudioRules}; the request DTO already checked signs and lengths. */
    private void requireDetails(Integer capacity, Integer sizeSqm, List<EquipmentItem> equipment) {
        if (capacity != null && capacity > studioRules.maxCapacity()) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST,
                    "Höchstens " + studioRules.maxCapacity() + " Personen");
        }
        if (sizeSqm != null && sizeSqm > studioRules.maxSizeSqm()) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST,
                    "Höchstens " + studioRules.maxSizeSqm() + " m²");
        }
        if (equipment != null && equipment.size() > studioRules.maxEquipment()) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST,
                    "Höchstens " + studioRules.maxEquipment() + " Ausstattungseinträge");
        }
    }

    private static Integer positiveOrNull(Integer value) {
        return value == null || value <= 0 ? null : value;
    }

    private static String textOrNull(String value) {
        return value == null || value.isBlank() ? null : value.strip();
    }

    /** A gallery, when sent, has exactly {@link StudioRules#imageCount()} images. */
    private void requireImageCount(List<byte[]> images) {
        if (images != null && images.size() != studioRules.imageCount()) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST,
                    "Es müssen genau " + studioRules.imageCount() + " Cubebilder hochgeladen werden");
        }
    }
}
