package com.bcube.studioservice.service.dto.request;

import com.fasterxml.jackson.annotation.JsonProperty;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.DecimalMax;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Positive;
import jakarta.validation.constraints.Size;
import lombok.AllArgsConstructor;
import lombok.Data;

import java.util.List;

@Data
@AllArgsConstructor
public class UpdateStudioRequest {
    private Long smartlockId;
    @NotBlank(message = "Straße ist erforderlich")
    @Size(max = 50, message = "Straße darf höchstens 50 Zeichen lang sein")
    private String street;
    private int plz;
    @NotBlank(message = "Stadt ist erforderlich")
    @Size(max = 50, message = "Stadt darf höchstens 50 Zeichen lang sein")
    private String city;
    @NotBlank(message = "Land ist erforderlich")
    @Size(max = 50, message = "Land darf höchstens 50 Zeichen lang sein")
    private String country;
    private byte[] image;
    // The count is checked against StudioRules (bcube.studio.rules.image-count) in AdminStudioImpl.
    private List<byte[]> images;
    @NotBlank(message = "Name ist erforderlich")
    @Size(max = 50, message = "Name darf höchstens 50 Zeichen lang sein")
    private String name;
    @NotBlank(message = "Beschreibung ist erforderlich")
    @Size(max = 1000, message = "Beschreibung darf höchstens 1000 Zeichen lang sein")
    private String description;
    private String location;
    @NotNull(message = "Stundensatz ist erforderlich")
    @Positive(message = "Stundensatz muss positiv sein")
    private Integer hourlyRateCents;
    /**
     * Optional map position. Both or neither; without them the address is geocoded (on update
     * only when the address changed, so a pin placed by hand stays put).
     */
    @DecimalMin(value = "-90", message = "Breitengrad muss zwischen -90 und 90 liegen")
    @DecimalMax(value = "90", message = "Breitengrad muss zwischen -90 und 90 liegen")
    private Double latitude;
    @DecimalMin(value = "-180", message = "Längengrad muss zwischen -180 und 180 liegen")
    @DecimalMax(value = "180", message = "Längengrad muss zwischen -180 und 180 liegen")
    private Double longitude;
    /** Optional: false hides the cube from visitors and stops new bookings; null keeps it. */
    @JsonProperty("isActive")
    private Boolean isActive;
}
