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
    /** Optional (user-service's settings); null for a private customer without one. */
    private BillingAddress billingAddress;

    public UserDto(Long id, String email, String phone, String firstName, String lastName) {
        this(id, email, phone, firstName, lastName, null);
    }

    public record BillingAddress(String company, String vatId, String street, String plz, String city, String country) {
    }
}
