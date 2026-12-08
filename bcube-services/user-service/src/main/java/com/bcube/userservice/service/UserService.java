package com.bcube.userservice.service;

import com.bcube.userservice.service.dto.BillingAddress;
import java.util.Map;
import com.bcube.userservice.service.dto.request.UpdateOwnUserRequest;
import com.bcube.userservice.service.dto.response.UserResponse;

public interface UserService {
    UserResponse getUserById(long id);
    UserResponse updateOwnUser(long userId, UpdateOwnUserRequest updateOwnUserRequest, String token);
    void deleteOwnAccount(long userId, String token);

    /** Records the current terms version and the age confirmation. */
    UserResponse acceptTerms(long userId);

    /** All empty clears it; an address is complete or absent; company / VAT ID need the address. */
    UserResponse updateBilling(long userId, BillingAddress billing);

    UserResponse updatePreferences(long userId, boolean bookingReminders);

    /** Everything stored about the user (GDPR Art. 15/20): profile, bookings, payments. */
    Map<String, Object> exportData(long userId);
}