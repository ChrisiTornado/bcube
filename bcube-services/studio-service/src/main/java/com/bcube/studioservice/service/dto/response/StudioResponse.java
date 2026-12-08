package com.bcube.studioservice.service.dto.response;

import com.fasterxml.jackson.annotation.JsonProperty;
import lombok.AllArgsConstructor;
import lombok.Data;

import java.time.Instant;
import java.util.List;
import com.bcube.studioservice.service.dto.EquipmentItem;

@Data
@AllArgsConstructor
public class StudioResponse {
    private Long id;
    private Long smartlockId;
    private String name;
    private String description;
    private String street;
    private int plz;
    private String city;
    private String country;
    private Double latitude;
    private Double longitude;
    private String imageBase64;
    private List<String> imageGalleryBase64;
    // Without this, Jackson's bean-property naming strips the "is" prefix from the isActive()
    // getter and serializes the field as "active" - matches the same fix already applied to
    // isAdmin elsewhere in this codebase (UserResponse/UserDto).
    @JsonProperty("isActive")
    private boolean isActive;
    private Instant createdAt;
    private Integer hourlyRateCents;
    /** Thumbnail of the first image, as a URL to fetch separately (lists). */
    private String thumbnailUrl;
    /** Display-size images as URLs to fetch separately (detail views). */
    private List<String> imageUrls;

    private Integer capacity;
    private Integer sizeSqm;
    private String houseRules;
    /** Detail views only (null in lists). */
    private List<EquipmentItem> equipment;
    /** Admins only (null for everyone else): customers get it with their confirmed booking. */
    private String accessInstructions;
}
