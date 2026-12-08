package com.bcube.paymentservice.client;

import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

@Data
@NoArgsConstructor
@AllArgsConstructor
public class UserDto {
    private Long id;
    private String email;
    private String phone;
    private String firstName;
    private String lastName;
    /** The address from the profile (null for accounts from before it was asked for). */
    private String street;
    private String plz;
    private String city;
    private String country;

    public UserDto(Long id, String email, String phone, String firstName, String lastName) {
        this(id, email, phone, firstName, lastName, null, null, null, null);
    }

    public boolean hasAddress() {
        return street != null && plz != null && city != null && country != null;
    }
}
