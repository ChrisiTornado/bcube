package com.bcube.bookingservice.service.dto.Classes;

import com.fasterxml.jackson.annotation.JsonProperty;
import lombok.AllArgsConstructor;
import lombok.Data;

@Data
@AllArgsConstructor
public class UserDto {
    private Long id;
    @JsonProperty("isAdmin")
    private boolean isAdmin;
    private String email;
    private String phone;
    private String firstName;
    private String lastName;
    /** The address from the account; null if not filled in yet. */
    private String street;
    private String plz;
    private String city;
    private String country;
    /** The reminder email; null (an older user-service) counts as on. */
    private Boolean bookingReminders;
    /** null from an older user-service counts as confirmed. */
    private Boolean emailVerified;
}
