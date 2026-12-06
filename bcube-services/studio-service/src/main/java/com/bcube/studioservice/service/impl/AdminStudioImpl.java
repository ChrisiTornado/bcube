package com.bcube.studioservice.service.impl;

import com.bcube.studioservice.client.BookingClient;
import com.bcube.studioservice.exception.GeocodingException;
import com.bcube.studioservice.persistance.entity.Studio;
import com.bcube.studioservice.persistance.repository.StudioRepository;
import com.bcube.studioservice.service.AdminStudioService;
import com.bcube.studioservice.service.dto.request.CreateStudioRequest;
import com.bcube.studioservice.service.dto.request.UpdateStudioRequest;
import com.bcube.studioservice.service.dto.response.DeleteResponse;
import com.bcube.studioservice.service.dto.response.StudioResponse;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.json.JSONArray;
import org.json.JSONObject;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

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

    @Override
    public StudioResponse createStudio(CreateStudioRequest createStudioRequest) {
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
                .build();

        // 4. speichern (Bilder werden skaliert und in studio_images abgelegt)
        Studio saved = studioRepository.save(studio);
        studioImageService.replaceImages(saved.getId(), images);

        // 5. StudioResponse zurückgeben
        return studioMapper.toDetail(saved, studioImageService.imagesOf(saved.getId()));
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
        return new DeleteResponse(true);
    }

    @Override
    public StudioResponse updateStudio(long id, UpdateStudioRequest request) {
        // 1. Bestehendes Studio aus DB holen
        Studio studio = studioRepository.findById(id)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Studio nicht gefunden mit ID: " + id));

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

        // 4. Felder aktualisieren
        studio.setSmartlockId(request.getSmartlockId());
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

        List<byte[]> images = StudioImageMapper.normalizeImages(request.getImages(), request.getImage());
        if (!images.isEmpty()) {
            studioImageService.replaceImages(studio.getId(), images);
        }

        // 5. speichern
        Studio updated = studioRepository.save(studio);

        // 6. Response zurückgeben
        return studioMapper.toDetail(updated, studioImageService.imagesOf(updated.getId()));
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

    private static final HttpClient GEOCODING_HTTP_CLIENT = HttpClient.newBuilder()
            .connectTimeout(Duration.ofSeconds(3))
            .build();

    private double[] geocodeCoordinates(String address) {
        try {
            String encodedAddress = URLEncoder.encode(address, StandardCharsets.UTF_8)
                    .replace("+", "%20");

            String url = "https://nominatim.openstreetmap.org/search?q=" + encodedAddress + "&format=json&limit=1";
            log.debug("Geocoding request URL: {}", url);

            HttpRequest request = HttpRequest.newBuilder()
                    .uri(URI.create(url))
                    .header("User-Agent", "bcube (christophe.andunda@gmail.com)")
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
}
