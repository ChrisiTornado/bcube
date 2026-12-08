package com.bcube.userservice.service.impl;

import com.bcube.userservice.config.LegalTerms;
import com.bcube.userservice.service.dto.BillingAddress;
import org.springframework.http.HttpStatus;
import org.springframework.web.server.ResponseStatusException;
import java.time.Instant;
import java.util.LinkedHashMap;
import java.util.Map;
import com.bcube.userservice.util.Emails;

import com.bcube.userservice.exception.EmailAlreadyTakenException;

import com.bcube.userservice.client.PaymentClient;

import com.bcube.userservice.client.BookingClient;
import com.bcube.userservice.exception.UserHasOpenBookingsException;
import com.bcube.userservice.exception.UserNotFoundException;
import com.bcube.userservice.persistance.entity.AuthProvider;
import com.bcube.userservice.persistance.entity.Role;
import com.bcube.userservice.persistance.entity.User;
import com.bcube.userservice.persistance.repository.UserRepository;
import com.bcube.userservice.service.UserService;
import com.bcube.userservice.service.dto.request.UpdateOwnUserRequest;
import com.bcube.userservice.service.dto.response.UserResponse;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.util.StringUtils;

@Service
@RequiredArgsConstructor
public class UserServiceImpl implements UserService {
    private final UserRepository userRepository;
    private final BookingClient bookingClient;
    private final MailService mailService;
    private final PaymentClient paymentClient;
    private final LegalTerms legalTerms;

    @Override
    public UserResponse getUserById(long id) {
        User user = userRepository.findById(id)
                .orElseThrow(() -> new UserNotFoundException("User nicht gefunden: " + id));

        return UserResponse.of(user, legalTerms.termsVersion());
    }

    @Override
    public UserResponse updateOwnUser(long userId, UpdateOwnUserRequest request, String token) {
        User user = userRepository.findById(userId)
                .orElseThrow(() -> new UserNotFoundException("User nicht gefunden: " + userId));
        boolean hadPhone = StringUtils.hasText(user.getPhone());

        // Google-supplied fields (name, email) aren't user-editable once Google has actually
        // provided them - only ever accept a change here for whichever of them is still blank
        // (i.e. genuinely missing, being filled in for the first time via the complete-profile
        // flow). Phone always comes from the user directly, regardless of auth provider.
        if (user.getAuthProvider() == AuthProvider.GOOGLE) {
            if (!StringUtils.hasText(user.getFirstName())) {
                user.setFirstName(request.getFirstName());
            }
            if (!StringUtils.hasText(user.getLastName())) {
                user.setLastName(request.getLastName());
            }
        } else {
            user.setFirstName(request.getFirstName());
            user.setLastName(request.getLastName());
            String email = Emails.normalize(request.getEmail());
            if (!user.getEmail().equalsIgnoreCase(email)
                    && userRepository.existsByEmailIgnoreCaseAndIdNot(email, user.getId())) {
                throw new EmailAlreadyTakenException("Diese E-Mail-Adresse wird bereits verwendet");
            }
            user.setEmail(email);
        }
        user.setPhone(request.getPhone());
        userRepository.save(user);

        // Google accounts give their phone number only here (completing the profile): this is
        // their registration, so they get the welcome voucher now, like email sign-ups.
        if (user.getAuthProvider() == AuthProvider.GOOGLE && !hadPhone && StringUtils.hasText(user.getPhone())) {
            paymentClient.grantWelcomeVoucher(user.getId(), user.getPhone(), token);
        }
        return UserResponse.of(user, legalTerms.termsVersion());
    }

    @Override
    public void deleteOwnAccount(long userId, String token) {
        User user = userRepository.findById(userId)
                .orElseThrow(() -> new UserNotFoundException("User nicht gefunden: " + userId));

        if (bookingClient.hasOpenBookings(user.getId(), token)) {
            throw new UserHasOpenBookingsException(
                    "Dein Account kann nicht gelöscht werden, da noch nicht alle Buchungen abgeschlossen sind. Bitte storniere zuerst alle aktiven Buchungen."
            );
        }

        // Saved cards live at Stripe under the user's customer: they go with the account.
        paymentClient.deleteCustomer(user.getId());
        userRepository.delete(user);
        mailService.sendAccountDeletedEmail(user.getEmail(), user.getFirstName());
    }

    @Override
    public UserResponse acceptTerms(long userId) {
        User user = find(userId);
        Instant now = Instant.now();
        user.setTermsVersion(legalTerms.termsVersion());
        user.setTermsAcceptedAt(now);
        user.setAdultConfirmedAt(now);
        return UserResponse.of(userRepository.save(user), legalTerms.termsVersion());
    }

    @Override
    public UserResponse updateBilling(long userId, BillingAddress billing) {
        User user = find(userId);
        String street = clean(billing.street());
        String plz = clean(billing.plz());
        String city = clean(billing.city());
        String country = clean(billing.country());
        int addressParts = (street == null ? 0 : 1) + (plz == null ? 0 : 1) + (city == null ? 0 : 1) + (country == null ? 0 : 1);
        if (addressParts != 0 && addressParts != 4) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Bitte Straße, PLZ, Ort und Land vollständig angeben");
        }
        String company = clean(billing.company());
        String vatId = clean(billing.vatId());
        if ((company != null || vatId != null) && addressParts == 0) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Für eine Firmenrechnung wird die Adresse benötigt");
        }
        user.setBillingCompany(company);
        user.setBillingVatId(vatId == null ? null : vatId.replace(" ", "").toUpperCase());
        user.setBillingStreet(street);
        user.setBillingPlz(plz);
        user.setBillingCity(city);
        user.setBillingCountry(country);
        return UserResponse.of(userRepository.save(user), legalTerms.termsVersion());
    }

    @Override
    public UserResponse updatePreferences(long userId, boolean bookingReminders) {
        User user = find(userId);
        user.setBookingReminders(bookingReminders);
        return UserResponse.of(userRepository.save(user), legalTerms.termsVersion());
    }

    @Override
    public Map<String, Object> exportData(long userId) {
        User user = find(userId);
        Map<String, Object> profile = new LinkedHashMap<>();
        profile.put("id", user.getId());
        profile.put("email", user.getEmail());
        profile.put("firstName", user.getFirstName());
        profile.put("lastName", user.getLastName());
        profile.put("phone", user.getPhone());
        profile.put("signIn", user.getAuthProvider());
        profile.put("createdAt", user.getCreatedAt());
        profile.put("termsVersion", user.getTermsVersion());
        profile.put("termsAcceptedAt", user.getTermsAcceptedAt());
        profile.put("adultConfirmedAt", user.getAdultConfirmedAt());
        profile.put("bookingReminders", user.isBookingReminders());
        profile.put("billingAddress", UserResponse.of(user, legalTerms.termsVersion()).getBillingAddress());

        Map<String, Object> export = new LinkedHashMap<>();
        export.put("exportedAt", Instant.now());
        export.put("profile", profile);
        export.put("bookings", bookingClient.exportFor(userId));
        export.put("payments", paymentClient.exportFor(userId));
        return export;
    }

    private User find(long userId) {
        return userRepository.findById(userId)
                .orElseThrow(() -> new UserNotFoundException("User nicht gefunden: " + userId));
    }

    private static String clean(String value) {
        return value == null || value.isBlank() ? null : value.strip();
    }
}
