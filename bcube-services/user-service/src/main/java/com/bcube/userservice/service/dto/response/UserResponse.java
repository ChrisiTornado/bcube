package com.bcube.userservice.service.dto.response;

import com.bcube.userservice.persistance.entity.Role;
import com.bcube.userservice.persistance.entity.User;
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
    private String street;
    private String plz;
    private String city;
    private String country;
    /** Name, phone and address are there; false = the apps ask for the missing ones. */
    private boolean profileComplete;
    private boolean bookingReminders;
    /** false = booking is blocked until the code from the confirmation mail is entered. */
    private boolean emailVerified;
    /** "de" or "en": the account's language (web, app and emails). */
    private String language;
    /** A new address waiting for its code (the profile shows the code field); null = none. */
    private String pendingEmail;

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
                user.getStreet(),
                user.getPlz(),
                user.getCity(),
                user.getCountry(),
                user.hasCompleteProfile(),
                user.isBookingReminders(),
                user.isEmailVerified(),
                user.getLanguage(),
                user.getPendingEmail()
        );
    }

    public static boolean hasAccepted(User user, String currentTermsVersion) {
        // Admins are operators, not customers: no terms / adult confirmation prompt.
        if (user.getRole() == Role.ADMIN) {
            return true;
        }
        return currentTermsVersion.equals(user.getTermsVersion()) && user.getAdultConfirmedAt() != null;
    }
}