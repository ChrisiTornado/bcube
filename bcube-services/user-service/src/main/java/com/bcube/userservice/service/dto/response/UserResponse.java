package com.bcube.userservice.service.dto.response;

import com.bcube.userservice.persistance.entity.Role;
import com.bcube.userservice.persistance.entity.User;
import com.bcube.userservice.service.dto.BillingAddress;
import com.bcube.userservice.persistance.entity.AuthProvider;
import com.fasterxml.jackson.annotation.JsonProperty;
import lombok.AllArgsConstructor;
import lombok.Data;

@Data
@AllArgsConstructor
public class UserResponse {
    private Long id;
    @JsonProperty("isAdmin")
    private boolean isAdmin;
    private String email;
    private String phone;
    private String firstName;
    private String lastName;
    private AuthProvider authProvider;
    /** Accepted the current terms version and confirmed being of age; false = ask (again). */
    private boolean termsAccepted;
    /** Null when none is set. */
    private BillingAddress billingAddress;
    private boolean bookingReminders;

    public static UserResponse of(User user, String currentTermsVersion) {
        return new UserResponse(
                user.getId(),
                user.getRole() == Role.ADMIN,
                user.getEmail(),
                user.getPhone(),
                user.getFirstName(),
                user.getLastName(),
                user.getAuthProvider(),
                hasAccepted(user, currentTermsVersion),
                billingOf(user),
                user.isBookingReminders()
        );
    }

    public static boolean hasAccepted(User user, String currentTermsVersion) {
        return currentTermsVersion.equals(user.getTermsVersion()) && user.getAdultConfirmedAt() != null;
    }

    private static BillingAddress billingOf(User user) {
        BillingAddress billing = new BillingAddress(user.getBillingCompany(), user.getBillingVatId(),
                user.getBillingStreet(), user.getBillingPlz(), user.getBillingCity(), user.getBillingCountry());
        boolean empty = billing.company() == null && billing.vatId() == null && billing.street() == null;
        return empty ? null : billing;
    }
}